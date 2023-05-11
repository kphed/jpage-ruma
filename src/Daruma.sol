// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {ERC721} from "src/base/ERC721.sol";
import {SafeTransferLib} from "solmate/utils/SafeTransferLib.sol";

interface IBook {
    function createPage(ERC721) external returns (address);
}

interface IPage {
    function deposit(uint256, address) external;

    function batchDeposit(uint256[] calldata, address) external;
}

contract Daruma is ERC721("J.Page | Daruma NFTs", "DARUMA") {
    using SafeTransferLib for address payable;

    // Browser-accessible alternative: https://meta.j.page/daruma/
    string public constant BASE_URI = "https://meta.j.page/daruma/";

    // Fixed value for `quantity` when minting a single Daruma NFT
    uint256 public constant SINGLE_QUANTITY = 1;

    // Mint price for each Daruma NFT
    uint256 public constant MINT_PRICE = 0.069 ether;

    // Creator of the Daruma NFTs and recipient of mint proceeds
    address payable public immutable creator;

    // Page contract for depositing Daruma NFTs for ultra-low gas derivatives
    IPage public immutable page;

    // Current Daruma NFT index (i.e. the next Daruma NFT ID to be minted)
    uint256 private _currentIndex;

    event Withdraw();

    error Zero();
    error Unauthorized();
    error InsufficientFunds();

    constructor(address payable _creator, IBook book) {
        if (_creator == address(0)) revert Zero();
        if (address(book) == address(0)) revert Zero();

        creator = _creator;
        page = IPage(book.createPage(this));
    }

    modifier onlyCreator() {
        if (msg.sender != creator) revert Unauthorized();

        _;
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

    function totalSupply() external view returns (uint256) {
        return _currentIndex;
    }

    function tokenURI(uint256 id) public pure override returns (string memory) {
        return string(abi.encodePacked(BASE_URI, _toString(id)));
    }

    /**
     * @notice Approve the Page contract to transfer Daruma NFTs on our behalf
     * @dev    Necessary when depositing Daruma NFTs for their proxy tokens
     */
    function approvePage() external onlyCreator {
        this.setApprovalForAll(address(page), true);
    }

    /**
     * @notice Withdraw mint proceeds to designated recipient
     */
    function withdraw() external onlyCreator {
        creator.safeTransferETH(address(this).balance);

        emit Withdraw();
    }

    /**
     * @notice Mint one Daruma NFT
     * @return id  uint256  Minted token ID
     */
    function mint() external payable returns (uint256 id) {
        // Revert if the value sent is less than the mint price
        if (msg.value != MINT_PRICE) revert InsufficientFunds();

        id = _currentIndex;

        // Mint the Daruma NFT
        _mint(address(this), id);

        // Increment the index
        unchecked {
            ++_currentIndex;
        }

        // Deposit the Daruma NFT into the Page contract on behalf of the minter
        page.deposit(id, msg.sender);
    }

    /**
     * @notice Mint multiple Daruma NFTs
     * @param  quantity  uint256    Number of Daruma NFTs to mint
     * @return ids       uint256[]  Minted token IDs
     */
    function batchMint(
        uint256 quantity
    ) external payable returns (uint256[] memory ids) {
        if (quantity == 0) revert Zero();

        // Revert if the value sent is less than the mint price for the quantity
        if (msg.value != MINT_PRICE * quantity) revert InsufficientFunds();

        ids = new uint256[](quantity);

        // Set the `ids` array elements to the minted NFT IDs
        // Bound by the caller-specified quantity parameter and should not overflow
        // If `i` somehow overflows, `batchDeposit` will revert since it checks
        // whether the owner of the id is msg.sender (i.e. this address)
        unchecked {
            for (uint256 i = _currentIndex; i < quantity; ++i) {
                ids[i] = i;

                // Mint the Daruma NFT
                _mint(address(this), i);

                // Increment the index
                ++_currentIndex;
            }
        }

        // Deposit the Daruma NFTs into the Page contract on behalf of the minter
        page.batchDeposit(ids, msg.sender);
    }
}
