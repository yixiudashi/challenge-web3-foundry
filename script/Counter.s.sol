// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import "forge-std/Script.sol";
import {Counter} from "../src/Counter.sol";
import {LoadAccounts} from "./LoadAccounts.s.sol";

contract CounterScript is LoadAccounts {
    Counter public counter;

    function run() public {
        vm.startBroadcast(privateKeyList[0]);
        counter = new Counter();
        counter.increment();
        console.log("Counter:", counter.number());

        // 转账给 Account1
        payable(addressList[1]).call{value: 100 ether}("");
        vm.stopBroadcast();

        printAllAccountsBalance();
    }
}
