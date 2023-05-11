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
    IPage public immutable page;

    constructor(IBook book) {
        page = IPage(book.createPage(this));
    }
}
