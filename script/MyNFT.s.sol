// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import "forge-std/Script.sol";
import {MyNFT} from "../src/MyNFT.sol";
import {LoadAccounts} from "./LoadAccounts.s.sol";

contract MyNFTScript is LoadAccounts {

    function run() public {
        vm.startBroadcast(0xb77f2e4eee5f215b091e308a41650c3b1212b739f1a6b74ded3893fd2a8cca73);
        new MyNFT();
        vm.stopBroadcast();
    }
}
