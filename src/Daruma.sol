// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {ERC721A as ERC721} from "ERC721A/ERC721A.sol";

interface IBook {
    function createPage(ERC721) external returns (address);
}

interface IPage {
    function deposit(uint256, address) external;

    function batchDeposit(uint256[] calldata, address) external;
}

contract Daruma is ERC721("J.Page | Daruma NFTs", "DARUMA") {
    uint256 public constant MINT_PRICE = 0.01 ether;
    uint256 public constant ONE = 1;

    address payable public immutable creator;
    IPage public immutable page;

    error Zero();
    error InsufficientFunds();

    constructor(address payable _creator, IBook book) {
        if (_creator == address(0)) revert Zero();
        if (address(book) == address(0)) revert Zero();

        creator = _creator;
        page = IPage(book.createPage(this));
    }

    /**
     * @notice Mint one Daruma NFT
     * @return id  uint256  Minted token ID
     */
    function mint() external payable returns (uint256 id) {
        // Revert if the value sent is less than the mint price
        if (msg.value != MINT_PRICE) revert InsufficientFunds();

        id = _nextTokenId();

        // Mint the Daruma NFT
        _mint(address(this), ONE);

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
        // Revert if the value sent is less than the mint price for the quantity
        if (msg.value != MINT_PRICE * quantity) revert InsufficientFunds();

        ids = new uint256[](quantity);

        // Set the `ids` array elements to the minted NFT IDs
        unchecked {
            for (uint256 i = _nextTokenId(); i < quantity; ++i) {
                ids[i] = i;
            }
        }

        // Mint the Daruma NFTs
        _mint(address(this), quantity);

        // Deposit the Daruma NFTs into the Page contract on behalf of the minter
        page.batchDeposit(ids, msg.sender);
    }
}
