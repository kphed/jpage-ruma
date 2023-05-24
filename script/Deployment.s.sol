// SPDX-License-Identifier: MIT
pragma solidity 0.8.20;

import "forge-std/Script.sol";

import {ERC721} from "solmate/tokens/ERC721.sol";
import {Ruma, IBook} from "src/Ruma.sol";

contract DeploymentScript is Script {
    IBook private constant BOOK =
        IBook(0x5E5713a0d915701F464DEbb66015adD62B2e6AE9);

    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");
        vm.startBroadcast(deployerPrivateKey);

        Ruma ruma = new Ruma(payable(vm.envAddress("CREATOR")), BOOK);

        console.log("Ruma", address(ruma));
        console.log("Ruma Page", address(ruma.page()));

        vm.stopBroadcast();
    }
}
