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

    // Fixed value for `quantity` when minting a single Daruma NFT
    uint256 public constant SINGLE_QUANTITY = 1;

    // Mint price for each Daruma NFT
    uint256 public constant MINT_PRICE = 0.069 ether;

    // Creator of the Daruma NFTs and recipient of mint proceeds
    address payable public immutable creator;

    // Page contract for depositing Daruma NFTs for ultra-low gas derivatives
    IPage public immutable page;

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
