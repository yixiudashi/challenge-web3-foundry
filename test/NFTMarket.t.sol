// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import {console} from "forge-std/console.sol";
import {IERC20Errors} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {MToken} from "../src/MToken.sol";
import {MyNFT} from "../src/MyNFT.sol";
import {NFTMarket} from "../src/NFTMarket.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";



contract NFTMarketTest is Test {
    NFTMarket public nftMarket;

    MyNFT public nft1;
    MyNFT public nft2;

    MToken public token1;
    MToken public token2;

    address public user1;
    address public user2;

    function setUp() public {
        nftMarket = new NFTMarket();

        nft1 = new MyNFT();
        nft2 = new MyNFT();

        token1 = new MToken();
        token2 = new MToken();

        user1 = makeAddr("user1");
        user2 = makeAddr("user2");
    }

    function test_List() public {
        // 铸造一个 nft
        nft1.mint(user1, 1);

        // user1 上架 nft1
        vm.startPrank(user2);
        vm.expectRevert(
            abi.encodeWithSelector(
                NFTMarket.NFTMarket__NotTheOwnerOrApproved.selector
            )
        );
        nftMarket.list(nft1, 1, token1, 100 ether);
        vm.stopPrank();

        vm.startPrank(user1);
        nftMarket.list(nft1, 1, token1, 100 ether);
        vm.stopPrank();
        (address seller, bool isActive) = nftMarket.listings(nft1, 1);
        assertEq(seller, user1);
        assertEq(isActive, true);
    }

    function test_Buy() public {
        // 铸造一个 nft
        nft1.mint(user1, 1);

        // 发钱
        deal(address(token1), user2, 500 ether);

        vm.startPrank(user1);
        nft1.approve(address(nftMarket), 1);
        nftMarket.list(nft1, 1, token1, 100 ether);
        vm.stopPrank();

        vm.startPrank(user2);
        token1.approve(address(nftMarket), 500 ether);
        nftMarket.buyNFT(nft1, 1, token1);
        vm.stopPrank();
        (address _seller, bool isActive) = nftMarket.listings(nft1, 1);
        assertEq(isActive, false);
        assertEq(token1.balanceOf(user2), 400 ether);
        assertEq(token1.balanceOf(user1), 100 ether);
        assertEq(nft1.ownerOf(1), user2);
    }
}
