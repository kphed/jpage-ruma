// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import {LibString} from "solmate/utils/LibString.sol";
import {SafeTransferLib} from "solmate/utils/SafeTransferLib.sol";
import {ERC721} from "src/base/ERC721.sol";

interface IBook {
    function createPage(ERC721) external returns (address);
}

interface IPage {
    function deposit(uint256, address) external;

    function batchDeposit(uint256[] calldata, address) external;
}

contract Daruma is ERC721("J.Page | Daruma NFTs", "DARUMA") {
    using SafeTransferLib for address payable;

    // Mint price for each Daruma NFT
    uint240 public constant MINT_PRICE = 0.069 ether;

    // Maximum supply of Daruma NFTs - currentIndex is zero-based, so
    // a token with ID/index 9,999 is the 10,000th and final Daruma NFT
    uint16 public constant MAX_SUPPLY = 10_000;

    // Browser-accessible alternative: https://meta.j.page/daruma/
    // TODO: Change to IPFS URI
    string public constant BASE_URI = "https://meta.j.page/daruma/";

    // Creator of the Daruma NFTs and recipient of mint proceeds
    address payable public immutable creator;

    // Page contract which provides derivatives
    IPage public immutable page;

    event Withdraw();

    error Zero();
    error Unauthorized();
    error InsufficientFunds();
    error MaxSupplyMinted();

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

    function tokenURI(uint256 id) public pure override returns (string memory) {
        return string(abi.encodePacked(BASE_URI, LibString.toString(id)));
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
     */
    function mint() external payable {
        // Revert if the max NFT supply has already been minted
        if (currentIndex == uint256(MAX_SUPPLY)) revert MaxSupplyMinted();

        // Revert if the value sent is less than the mint price
        if (msg.value != uint256(MINT_PRICE)) revert InsufficientFunds();

        // Mint the Daruma NFT and deposit into Page on behalf of the minter
        page.deposit(_mint(address(this)), msg.sender);
    }

    /**
     * @notice Mint multiple Daruma NFTs
     * @param  quantity  uint256  Number of Daruma NFTs to mint
     */
    function batchMint(uint256 quantity) external payable {
        // Revert if the max NFT supply has already been minted or will be exceeded
        if (currentIndex + quantity > uint256(MAX_SUPPLY))
            revert MaxSupplyMinted();

        // Revert if the mint quantity is zero
        if (quantity == 0) revert Zero();

        // Revert if the value sent is less than the mint price for the quantity
        if (msg.value != uint256(MINT_PRICE) * quantity)
            revert InsufficientFunds();

        uint256[] memory ids = new uint256[](quantity);

        // Set the `ids` array elements to the minted NFT IDs which will be used later
        // Bound by the `quantity` parameter and should not overflow unless the
        // caller spends an unrealistic amount of ETH to carry out the attack.
        // If `i` somehow overflows, `batchDeposit` will revert since it checks
        // whether the owner of the id is msg.sender (i.e. this address)
        for (uint256 i; i < quantity; ) {
            // Mint the Daruma NFT
            ids[i] = _mint(address(this));

            unchecked {
                ++i;
            }
        }

        // Deposit the Daruma NFTs into the Page contract on behalf of the minter
        page.batchDeposit(ids, msg.sender);
    }
}
