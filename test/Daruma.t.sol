// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import "forge-std/Test.sol";
import {Daruma, IBook} from "src/Daruma.sol";

interface IPage {
    function ownerOf(uint256) external view returns (address);

    function balanceOf(address, uint256) external view returns (uint256);
}

contract DarumaTest is Test {
    IBook private constant BOOK =
        IBook(0xAe2563b4315469bF6bdD41A6ea26157dE57Ed94e);

    Daruma private immutable daruma;
    uint256 private immutable mintPrice;
    uint256 private immutable maxSupply;
    address private immutable page;

    event Transfer(
        address indexed from,
        address indexed to,
        uint256 indexed id
    );
    event ApprovalForAll(
        address indexed owner,
        address indexed operator,
        bool approved
    );
    event Withdraw();

    // For testing funds withdrawal
    receive() external payable {}

    constructor() {
        daruma = new Daruma(payable(address(this)), BOOK);
        mintPrice = daruma.MINT_PRICE();
        maxSupply = daruma.MAX_SUPPLY();
        page = address(daruma.page());

        // Approves the Page contract to transfer Daruma NFTs on behalf of itself
        // Necessary when depositing Daruma NFTs for their proxies
        daruma.approvePage();
    }

    function _toString(
        uint256 value
    ) internal pure virtual returns (string memory str) {
        assembly {
            // The maximum value of a uint256 contains 78 digits (1 byte per digit), but
            // we allocate 0xa0 bytes to keep the free memory pointer 32-byte word aligned.
            // We will need 1 word for the trailing zeros padding, 1 word for the length,
            // and 3 words for a maximum of 78 digits. Total: 5 * 0x20 = 0xa0.
            let m := add(mload(0x40), 0xa0)
            // Update the free memory pointer to allocate.
            mstore(0x40, m)
            // Assign the `str` to the end.
            str := sub(m, 0x20)
            // Zeroize the slot after the string.
            mstore(str, 0)

            // Cache the end of the memory to calculate the length later.
            let end := str

            // We write the string from rightmost digit to leftmost digit.
            // The following is essentially a do-while loop that also handles the zero case.
            // prettier-ignore
            for { let temp := value } 1 {} {
                str := sub(str, 1)
                // Write the character to the pointer.
                // The ASCII index of the '0' character is 48.
                mstore8(str, add(48, mod(temp, 10)))
                // Keep dividing `temp` until zero.
                temp := div(temp, 10)
                // prettier-ignore
                if iszero(temp) { break }
            }

            let length := sub(end, str)
            // Move the pointer 32 bytes leftwards to make room for the length.
            str := sub(str, 0x20)
            // Store the length.
            mstore(str, length)
        }
    }

    /*//////////////////////////////////////////////////////////////
                             tokenURI
    //////////////////////////////////////////////////////////////*/

    function testTokenURI() external {
        uint256 id = daruma.currentIndex();

        daruma.mint{value: mintPrice}();

        string memory tokenURI = string(
            abi.encodePacked(daruma.BASE_URI(), _toString(id))
        );

        assertEq(tokenURI, daruma.tokenURI(id));
    }

    /*//////////////////////////////////////////////////////////////
                             approvePage
    //////////////////////////////////////////////////////////////*/

    function testCannotApprovePageUnauthorized(
        address unauthorizedCaller
    ) external {
        vm.assume(unauthorizedCaller != address(this));

        assertTrue(unauthorizedCaller != daruma.creator());

        vm.prank(unauthorizedCaller);
        vm.expectRevert(Daruma.Unauthorized.selector);

        daruma.approvePage();
    }

    function testApprovePage() external {
        assertEq(address(this), daruma.creator());

        vm.expectEmit(true, true, false, true, address(daruma));

        emit ApprovalForAll(address(daruma), page, true);

        daruma.approvePage();
    }

    /*//////////////////////////////////////////////////////////////
                             withdraw
    //////////////////////////////////////////////////////////////*/

    function testCannotWithdrawUnauthorized(
        address unauthorizedCaller
    ) external {
        vm.assume(unauthorizedCaller != address(this));

        assertTrue(unauthorizedCaller != daruma.creator());

        vm.prank(unauthorizedCaller);
        vm.expectRevert(Daruma.Unauthorized.selector);

        daruma.withdraw();
    }

    function testWithdraw(uint8 quantity) external {
        vm.assume(quantity != 0);

        uint256 msgValue = quantity * mintPrice;

        daruma.batchMint{value: msgValue}(quantity);

        uint256 creatorBalanceBefore = address(this).balance;

        assertEq(msgValue, address(daruma).balance);
        assertEq(address(this), daruma.creator());

        vm.expectEmit(false, false, false, true, address(daruma));

        emit Withdraw();

        daruma.withdraw();

        assertEq(0, address(daruma).balance);
        assertEq(creatorBalanceBefore + msgValue, address(this).balance);
    }

    /*//////////////////////////////////////////////////////////////
                             mint
    //////////////////////////////////////////////////////////////*/

    function testCannotMintInsufficientFunds() external {
        vm.expectRevert(Daruma.InsufficientFunds.selector);

        daruma.mint{value: mintPrice - 1}();
    }

    function testCannotMintMaxSupplyMinted() external {
        vm.deal(address(this), mintPrice * maxSupply);

        daruma.batchMint{value: mintPrice * maxSupply}(maxSupply);

        assertEq(daruma.currentIndex(), maxSupply);

        vm.deal(address(this), mintPrice);
        vm.expectRevert(Daruma.MaxSupplyMinted.selector);

        daruma.mint{value: mintPrice}();
    }

    function testMint() external {
        uint256 id = daruma.currentIndex();

        vm.expectRevert("NOT_MINTED");

        daruma.ownerOf(id);

        vm.expectEmit(true, true, true, true, address(daruma));

        emit Transfer(address(daruma), page, id);

        uint256 _id = daruma.currentIndex();

        daruma.mint{value: mintPrice}();

        assertEq(id, _id);
        assertEq(page, daruma.ownerOf(id));
        assertEq(address(this), IPage(page).ownerOf(id));
        assertEq(1, daruma.balanceOf(page));
        assertEq(1, IPage(page).balanceOf(address(this), id));
        assertTrue(daruma.currentIndex() < maxSupply);
    }

    /*//////////////////////////////////////////////////////////////
                             batchMint
    //////////////////////////////////////////////////////////////*/

    function testCannotBatchMintZero() external {
        vm.expectRevert(Daruma.Zero.selector);

        daruma.batchMint(0);
    }

    function testCannotBatchMintInsufficientFunds(uint8 quantity) external {
        vm.assume(quantity != 0);

        uint256 msgValue = quantity * mintPrice - 1;

        vm.expectRevert(Daruma.InsufficientFunds.selector);

        daruma.batchMint{value: msgValue}(quantity);
    }

    function testCannotBatchMintMaxSupplyMinted() external {
        vm.deal(address(this), mintPrice * maxSupply);

        daruma.batchMint{value: mintPrice * maxSupply}(maxSupply);

        assertEq(daruma.currentIndex(), maxSupply);

        vm.deal(address(this), mintPrice);
        vm.expectRevert(Daruma.MaxSupplyMinted.selector);

        daruma.batchMint{value: mintPrice}(1);
    }

    function testBatchMint() external {
        uint256 quantity = 10;
        uint256 msgValue = quantity * mintPrice;
        uint256 startingId = daruma.currentIndex();

        vm.expectEmit(true, true, true, true, address(daruma));

        emit Transfer(address(daruma), page, startingId);

        daruma.batchMint{value: msgValue}(quantity);

        for (uint256 i = startingId; i < startingId + quantity; ) {
            assertEq(page, daruma.ownerOf(i));
            assertEq(address(this), IPage(page).ownerOf(i));
            assertEq(1, IPage(page).balanceOf(address(this), i));
            assertTrue(daruma.currentIndex() < maxSupply);

            unchecked {
                ++i;
            }
        }

        assertEq(quantity, daruma.balanceOf(page));
    }

    function testBatchMintFuzz(uint8 quantity) external {
        vm.assume(quantity != 0);

        uint256 msgValue = quantity * mintPrice;
        uint256 startingId = daruma.currentIndex();

        vm.expectEmit(true, true, true, true, address(daruma));

        emit Transfer(address(daruma), page, startingId);

        daruma.batchMint{value: msgValue}(quantity);

        for (uint256 i = startingId; i < startingId + quantity; ) {
            assertEq(page, daruma.ownerOf(i));
            assertEq(address(this), IPage(page).ownerOf(i));
            assertEq(1, IPage(page).balanceOf(address(this), i));
            assertTrue(daruma.currentIndex() < maxSupply);

            unchecked {
                ++i;
            }
        }

        assertEq(quantity, daruma.balanceOf(page));
    }
}
