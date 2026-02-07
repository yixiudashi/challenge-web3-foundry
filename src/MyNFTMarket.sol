// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract MyNFTMarket is ReentrancyGuard {
    using SafeERC20 for IERC20;
    IERC20 public token;

    struct Listing {
        address seller;
        uint256 price;
        bool isActive;
        uint256 tokenId;
        address nftContractAddress;
    }
    uint256 public latestListingId;
    mapping(uint256 => Listing) public listings;

    constructor(address _token) {
        require(_token != address(0), "Invalid token address");
        require(IERC20(_token).totalSupply() > 0, "Token must have a total supply");
        token = IERC20(_token);
    }

    function list(address _nftContractAddress, uint256 _tokenId, uint256 _price) public returns (uint256) {
        // 检查价格 > 0
        require(_price > 0, "Price must be greater than 0");

        // 检查nftContractAddress是否为有效合约
        require(_nftContractAddress != address(0), "Invalid nftContractAddress");

        // 检查sender是nft的所有者
        address owner = IERC721(_nftContractAddress).ownerOf(_tokenId);
        require(
            owner == msg.sender ||
            IERC721(_nftContractAddress).getApproved(_tokenId) == msg.sender ||
            IERC721(_nftContractAddress).isApprovedForAll(owner, msg.sender),
            "Not the owner or approved"
        );

        // 创建上架信息
        listings[++latestListingId] = Listing({
            seller: msg.sender,
            price: _price,
            isActive: true,
            tokenId: _tokenId,
            nftContractAddress: _nftContractAddress
        });

        return latestListingId;
    }

    function cancelListing(uint256 _listingId) public {
        Listing storage listing = listings[_listingId];
        require(listing.seller == msg.sender, "Not the seller");
        require(listing.isActive, "Listing is not active");
        listing.isActive = false;
    }

    function buyNFT(uint256 _listingId) public {
        Listing storage listing = listings[_listingId];
        require(listing.isActive, "Listing is not active");
        require(token.balanceOf(msg.sender) >= listing.price, "Insufficient balance");

        listing.isActive = false;
        // 转移token
        token.safeTransferFrom(msg.sender, listing.seller, listing.price);

        // 转移nft
        IERC721(listing.nftContractAddress).safeTransferFrom(listing.seller, msg.sender, listing.tokenId);
    }

    function tokensReceived(address from, uint256 amount, bytes calldata data) public nonReentrant returns (bool) {
        // 检查sender是token合约
        require(msg.sender == address(token), "Not the token contract");
        
        // 解析数据
        require(data.length == 32, "Data must be 32 bytes");
        uint256 listingId = abi.decode(data, (uint256));
        Listing storage listing = listings[listingId];
        require(listing.isActive, "Listing is not active");
        require(amount == listing.price, "Amount must be the price");

        // 保存seller地址（在状态更新前）
        address seller = listing.seller;
        
        // 更新状态（遵循CEI模式：Checks-Effects-Interactions）
        listing.isActive = false;

        // 转移token给seller（token已经从from转移到合约，现在转给seller）
        token.safeTransfer(seller, listing.price);

        // 转移nft给买家（from是买家）
        IERC721(listing.nftContractAddress).safeTransferFrom(seller, from, listing.tokenId);

        return true;
    }
}
