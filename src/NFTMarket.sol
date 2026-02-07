// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IERC721} from "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract NFTMarket is ReentrancyGuard {
    using SafeERC20 for IERC20;

    struct Listing {
        address seller;
        mapping(IERC20 => uint256) price;
        bool isActive;
    }
    mapping(IERC721 => mapping(uint256 => Listing)) public listings;

    error NFTMarket__InvalidPrice();
    error NFTMarket__InvalidNFTContract();
    error NFTMarket__NotTheOwnerOrApproved();
    error NFTMarket__ListingIsNotActive();
    error NFTMarket__InsufficientBalance();
    error NFTMarket__NotTheSeller();
    error NFTMarket__DataTooShort();
    error NFTMarket__NoPriceForThisToken();
    error NFTMarket__AmountMustBeThePrice();
    error NFTMarket__InvalidToken();
    constructor() {}

    function list(IERC721 _nftContract, uint256 _tokenId, IERC20 _token, uint256 _price) public returns (uint256) {
        // 检查价格 > 0
        require(_price > 0, NFTMarket__InvalidPrice());
        require(address(_token) != address(0), NFTMarket__InvalidToken());
        // 检查nftContractAddress是否为有效合约
        require(address(_nftContract) != address(0), NFTMarket__InvalidNFTContract());

        // 检查sender是nft的所有者
        address owner = _nftContract.ownerOf(_tokenId);
        require(
            owner == msg.sender ||
            _nftContract.getApproved(_tokenId) == msg.sender ||
            _nftContract.isApprovedForAll(owner, msg.sender),
            NFTMarket__NotTheOwnerOrApproved()
        );

        // 创建上架信息
        Listing storage listing = listings[_nftContract][_tokenId];
        if (!listing.isActive) {
            listing.seller = msg.sender;
            listing.isActive = true;
        }
        listing.price[_token] = _price;

        return _tokenId;
    }

    function cancelListing(IERC721 _nftContract, uint256 _tokenId) public {
        Listing storage listing = listings[_nftContract][_tokenId];
        require(listing.seller == msg.sender, NFTMarket__NotTheSeller());
        require(listing.isActive, NFTMarket__ListingIsNotActive());
        listing.isActive = false;
    }

    function buyNFT(IERC721 _nftContract, uint256 _tokenId, IERC20 _token) public {
        Listing storage listing = listings[_nftContract][_tokenId];
        require(listing.isActive, NFTMarket__ListingIsNotActive());
        require(_token.balanceOf(msg.sender) >= listing.price[_token], NFTMarket__InsufficientBalance());

        listing.isActive = false;
        // 转移token
        _token.safeTransferFrom(msg.sender, listing.seller, listing.price[_token]);

        // 转移nft
        _nftContract.safeTransferFrom(listing.seller, msg.sender, _tokenId);
    }

    function tokensReceived(address from, uint256 amount, bytes calldata data) public nonReentrant returns (bool) {
        // 解析数据
        require(data.length >= 64, NFTMarket__DataTooShort());
        (IERC721 nftContract, uint256 tokenId, IERC20 token) = abi.decode(data, (IERC721, uint256, IERC20));
        Listing storage listing = listings[nftContract][tokenId];
        require(listing.isActive, NFTMarket__ListingIsNotActive());
        require(listing.price[token] > 0, NFTMarket__NoPriceForThisToken());
        require(amount == listing.price[token], NFTMarket__AmountMustBeThePrice());

        // 保存seller地址（在状态更新前）
        address seller = listing.seller;

        // 更新状态（遵循CEI模式：Checks-Effects-Interactions）
        listing.isActive = false;

        // 转移token给seller（token已经从from转移到合约，现在转给seller）
        token.safeTransfer(seller, listing.price[token]);

        // 转移nft给买家（from是买家）
        nftContract.safeTransferFrom(seller, from, tokenId);

        return true;
    }
}
