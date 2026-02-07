// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import "forge-std/Script.sol";
import {MyToken} from "../src/MyToken.sol";

contract MTokenScript is Script {

    function run() public {
        vm.startBroadcast();
        new MyToken();
        vm.stopBroadcast();
    }
}
