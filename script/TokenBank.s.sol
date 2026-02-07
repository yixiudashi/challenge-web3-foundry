// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import "forge-std/Script.sol";
import {LoadAccounts} from "./LoadAccounts.s.sol";

import {MToken} from "../src/MToken.sol";
import {TokenBank} from "../src/TokenBank.sol";

contract TokenBankScript is LoadAccounts {
    MToken public token;
    TokenBank public bank;

    function run() public {
        vm.startBroadcast(privateKeyList[0]);
        token = new MToken();
        bank = new TokenBank(address(token));

        // 转给 A1 100 MTK
        token.transfer(addressList[1], 100 * 10 ** 18);

        vm.stopBroadcast();

        console.log("A0 Token:", token.balanceOf(addressList[0]) / 1 ether);
        console.log("A1 Token:", token.balanceOf(addressList[1]) / 1 ether);

        // A1 存入银行 10
        vm.startBroadcast(privateKeyList[1]);
        token.approve(address(bank), 10 * 10 ** 18);
        bank.deposit(10 * 10 ** 18);
        vm.stopBroadcast();

        console.log("A0 Token:", token.balanceOf(addressList[0]) / 1 ether);
        console.log("A1 Token:", token.balanceOf(addressList[1]) / 1 ether);
        console.log("A1 Bank:", bank.balances(addressList[1]) / 1 ether);

        // // A0 提现 10
        // vm.startBroadcast(privateKeyList[0]);
        // bank.withdraw(10 * 10 ** 18);
        // vm.stopBroadcast();

        // console.log("A0 Token:", token.balanceOf(addressList[0]) / 1 ether);
        // console.log("A1 Token:", token.balanceOf(addressList[1]) / 1 ether);
        // console.log("A1 Bank:", bank.balances(addressList[1]) / 1 ether);

        // A1 提现 10
        vm.startBroadcast(privateKeyList[1]);
        bank.withdraw(10 * 10 ** 18);
        vm.stopBroadcast();

        console.log("A0 Token:", token.balanceOf(addressList[0]) / 1 ether);
        console.log("A1 Token:", token.balanceOf(addressList[1]) / 1 ether);
        console.log("A1 Bank:", bank.balances(addressList[1]) / 1 ether);
    }
}
