// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import "forge-std/Script.sol";
import {MyNFT} from "../src/MyNFT.sol";
import {LoadAccounts} from "./LoadAccounts.s.sol";

contract MyNFTScript is LoadAccounts {

    function run() public {
        vm.startBroadcast();
        new MyNFT();
        vm.stopBroadcast();
    }
}
