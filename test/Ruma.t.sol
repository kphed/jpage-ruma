// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import "forge-std/Test.sol";
import {Ruma, IBook} from "src/Ruma.sol";

interface IPage {
    function ownerOf(uint256) external view returns (address);

    function balanceOf(address, uint256) external view returns (uint256);
}

contract RumaTest is Test {
    IBook private constant BOOK =
        IBook(0x5E5713a0d915701F464DEbb66015adD62B2e6AE9);

    Ruma private immutable ruma;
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
        ruma = new Ruma(payable(address(this)), BOOK);
        mintPrice = ruma.MINT_PRICE();
        maxSupply = ruma.MAX_SUPPLY();
        page = address(ruma.page());

        // Approves the Page contract to transfer Ruma NFTs on behalf of itself
        // Necessary when depositing Ruma NFTs for their proxies
        ruma.approvePage();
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
        uint256 id = ruma.currentIndex();

        ruma.mint{value: mintPrice}();

        string memory tokenURI = string(
            abi.encodePacked(ruma.BASE_URI(), _toString(id))
        );

        assertEq(tokenURI, ruma.tokenURI(id));
    }

    /*//////////////////////////////////////////////////////////////
                             approvePage
    //////////////////////////////////////////////////////////////*/

    function testCannotApprovePageUnauthorized(
        address unauthorizedCaller
    ) external {
        vm.assume(unauthorizedCaller != address(this));

        assertTrue(unauthorizedCaller != ruma.creator());

        vm.prank(unauthorizedCaller);
        vm.expectRevert(Ruma.Unauthorized.selector);

        ruma.approvePage();
    }

    function testApprovePage() external {
        assertEq(address(this), ruma.creator());

        vm.expectEmit(true, true, false, true, address(ruma));

        emit ApprovalForAll(address(ruma), page, true);

        ruma.approvePage();
    }

    /*//////////////////////////////////////////////////////////////
                             withdraw
    //////////////////////////////////////////////////////////////*/

    function testCannotWithdrawUnauthorized(
        address unauthorizedCaller
    ) external {
        vm.assume(unauthorizedCaller != address(this));

        assertTrue(unauthorizedCaller != ruma.creator());

        vm.prank(unauthorizedCaller);
        vm.expectRevert(Ruma.Unauthorized.selector);

        ruma.withdraw();
    }

    function testWithdraw(uint8 quantity) external {
        vm.assume(quantity != 0);

        uint256 msgValue = quantity * mintPrice;

        ruma.batchMint{value: msgValue}(quantity);

        uint256 creatorBalanceBefore = address(this).balance;

        assertEq(msgValue, address(ruma).balance);
        assertEq(address(this), ruma.creator());

        vm.expectEmit(false, false, false, true, address(ruma));

        emit Withdraw();

        ruma.withdraw();

        assertEq(0, address(ruma).balance);
        assertEq(creatorBalanceBefore + msgValue, address(this).balance);
    }

    /*//////////////////////////////////////////////////////////////
                             mint
    //////////////////////////////////////////////////////////////*/

    function testCannotMintInsufficientFunds() external {
        vm.expectRevert(Ruma.InsufficientFunds.selector);

        ruma.mint{value: mintPrice - 1}();
    }

    function testCannotMintMaxSupplyMinted() external {
        vm.deal(address(this), mintPrice * maxSupply);

        ruma.batchMint{value: mintPrice * maxSupply}(maxSupply);

        assertEq(ruma.currentIndex(), maxSupply);

        vm.deal(address(this), mintPrice);
        vm.expectRevert(Ruma.MaxSupplyMinted.selector);

        ruma.mint{value: mintPrice}();
    }

    function testMint() external {
        uint256 id = ruma.currentIndex();

        vm.expectRevert("NOT_MINTED");

        ruma.ownerOf(id);

        vm.expectEmit(true, true, true, true, address(ruma));

        emit Transfer(address(ruma), page, id);

        uint256 _id = ruma.currentIndex();

        ruma.mint{value: mintPrice}();

        assertEq(id, _id);
        assertEq(page, ruma.ownerOf(id));
        assertEq(address(this), IPage(page).ownerOf(id));
        assertEq(1, ruma.balanceOf(page));
        assertEq(1, IPage(page).balanceOf(address(this), id));
        assertTrue(ruma.currentIndex() < maxSupply);
    }

    /*//////////////////////////////////////////////////////////////
                             batchMint
    //////////////////////////////////////////////////////////////*/

    function testCannotBatchMintZero() external {
        vm.expectRevert(Ruma.Zero.selector);

        ruma.batchMint(0);
    }

    function testCannotBatchMintInsufficientFunds(uint8 quantity) external {
        vm.assume(quantity != 0);

        uint256 msgValue = quantity * mintPrice - 1;

        vm.expectRevert(Ruma.InsufficientFunds.selector);

        ruma.batchMint{value: msgValue}(quantity);
    }

    function testCannotBatchMintMaxSupplyMinted() external {
        vm.deal(address(this), mintPrice * maxSupply);

        ruma.batchMint{value: mintPrice * maxSupply}(maxSupply);

        assertEq(ruma.currentIndex(), maxSupply);

        vm.deal(address(this), mintPrice);
        vm.expectRevert(Ruma.MaxSupplyMinted.selector);

        ruma.batchMint{value: mintPrice}(1);
    }

    function testBatchMint() external {
        uint256 quantity = 10;
        uint256 msgValue = quantity * mintPrice;
        uint256 startingId = ruma.currentIndex();

        vm.expectEmit(true, true, true, true, address(ruma));

        emit Transfer(address(ruma), page, startingId);

        ruma.batchMint{value: msgValue}(quantity);

        for (uint256 i = startingId; i < startingId + quantity; ) {
            assertEq(page, ruma.ownerOf(i));
            assertEq(address(this), IPage(page).ownerOf(i));
            assertEq(1, IPage(page).balanceOf(address(this), i));
            assertTrue(ruma.currentIndex() < maxSupply);

            unchecked {
                ++i;
            }
        }

        assertEq(quantity, ruma.balanceOf(page));
    }

    function testBatchMintFuzz(uint8 quantity) external {
        vm.assume(quantity != 0);

        uint256 msgValue = quantity * mintPrice;
        uint256 startingId = ruma.currentIndex();

        vm.expectEmit(true, true, true, true, address(ruma));

        emit Transfer(address(ruma), page, startingId);

        ruma.batchMint{value: msgValue}(quantity);

        for (uint256 i = startingId; i < startingId + quantity; ) {
            assertEq(page, ruma.ownerOf(i));
            assertEq(address(this), IPage(page).ownerOf(i));
            assertEq(1, IPage(page).balanceOf(address(this), i));
            assertTrue(ruma.currentIndex() < maxSupply);

            unchecked {
                ++i;
            }
        }

        assertEq(quantity, ruma.balanceOf(page));
    }
}
