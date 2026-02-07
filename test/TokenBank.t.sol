// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import {console} from "forge-std/console.sol";
import {IERC20Errors} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {MToken} from "../src/MToken.sol";
import {TokenBank} from "../src/TokenBank.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";



contract TokenBankTest is Test {
    TokenBank public tokenBank;
    MToken public token;

    address public user1;
    address public user2;
    address public user3;
    address public user4;
    address public user5;

    function setUp() public {
        token = new MToken();
        user1 = makeAddr("user1");
        user2 = makeAddr("user2");
        user3 = makeAddr("user3");
        user4 = makeAddr("user4");
        user5 = makeAddr("user5");

        token.transfer(user1, 100 ether);
        assertEq(token.balanceOf(user1), 100 ether);
        token.transfer(user2, 200 ether);
        assertEq(token.balanceOf(user2), 200 ether);
        token.transfer(user3, 300 ether);
        assertEq(token.balanceOf(user3), 300 ether);
        token.transfer(user4, 400 ether);
        assertEq(token.balanceOf(user4), 400 ether);

        tokenBank = new TokenBank(address(token));
    }

    function testFuzz_Deposit(uint256 depositAmount) public {
        vm.startPrank(user1);
        uint256 startBalance = tokenBank.balances(user1);
        token.approve(address(tokenBank), depositAmount);

        if (depositAmount > token.balanceOf(user1)) {
            vm.expectRevert(
                abi.encodeWithSelector(
                    IERC20Errors.ERC20InsufficientBalance.selector,
                    user1,
                    token.balanceOf(user1),
                    depositAmount
                )
            );
            tokenBank.deposit(depositAmount);
        } else {
            tokenBank.deposit(depositAmount);
            assertEq(tokenBank.balances(user1), depositAmount + startBalance);
        }
        vm.stopPrank();
    }

    function testFuzz_Rank(uint256 withdrawAmount1, uint256 withdrawAmount2, uint256 withdrawAmount3, uint256 withdrawAmount4) public {
        // 限制每个存款金额不超过对应用户的余额，最小值为 1 wei
        withdrawAmount1 = bound(withdrawAmount1, 1, token.balanceOf(user1));
        withdrawAmount2 = bound(withdrawAmount2, 1, token.balanceOf(user2));
        withdrawAmount3 = bound(withdrawAmount3, 1, token.balanceOf(user3));
        withdrawAmount4 = bound(withdrawAmount4, 1, token.balanceOf(user4));

        vm.startPrank(user1);
        token.approve(address(tokenBank), withdrawAmount1);
        tokenBank.deposit(withdrawAmount1);
        vm.stopPrank();

        vm.startPrank(user2);
        token.approve(address(tokenBank), withdrawAmount2);
        tokenBank.deposit(withdrawAmount2);
        vm.stopPrank();

        vm.startPrank(user3);
        token.approve(address(tokenBank), withdrawAmount3);
        tokenBank.deposit(withdrawAmount3);
        vm.stopPrank();

        vm.startPrank(user4);
        token.approve(address(tokenBank), withdrawAmount4);
        tokenBank.deposit(withdrawAmount4);
        vm.stopPrank();

        console.log("balance1", tokenBank.balances(tokenBank.balanceRank(0)));
        console.log("balance2", tokenBank.balances(tokenBank.balanceRank(1)));
        console.log("balance3", tokenBank.balances(tokenBank.balanceRank(2)));
        console.log("balance4", tokenBank.balances(tokenBank.balanceRank(3)));
        assertEq(tokenBank.balances(tokenBank.balanceRank(0)) >= tokenBank.balances(tokenBank.balanceRank(1)), true, "balance1 > balance2");
        assertEq(tokenBank.balances(tokenBank.balanceRank(1)) >= tokenBank.balances(tokenBank.balanceRank(2)), true, "balance2 > balance3");
        assertEq(tokenBank.balances(tokenBank.balanceRank(2)) >= tokenBank.balances(tokenBank.balanceRank(3)), true, "balance3 > balance4");
    }

    function testFuzz_Withdraw(uint256 withdrawAmount) public {
        withdrawAmount = bound(withdrawAmount, 1, token.balanceOf(user1));

        vm.startPrank(user1);
        token.approve(address(tokenBank), withdrawAmount);
        tokenBank.deposit(withdrawAmount);

        vm.expectRevert(
            abi.encodeWithSelector(
                Ownable.OwnableUnauthorizedAccount.selector,
                user1
            )
        );
        tokenBank.withdraw(withdrawAmount);

        vm.stopPrank();
        uint256 startBalance = token.balanceOf(tokenBank.owner());
        vm.startPrank(tokenBank.owner());
        tokenBank.withdraw(withdrawAmount);
        assertEq(token.balanceOf(tokenBank.owner()), startBalance + withdrawAmount);
        vm.stopPrank();
    }
}
