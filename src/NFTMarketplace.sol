// SPDX-License-Identifier: Unlicense
pragma solidity ^0.8.24;

import "../lib/openzeppelin-contracts/contracts/access/Ownable.sol";
import "../lib/openzeppelin-contracts/contracts/token/ERC721/IERC721.sol";
import "../lib/openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";


contract NFTMarketplace is Ownable, ReentrancyGuard {

    struct Listing {
        address seller;
        address nftAddress;
        uint256 tokenId;
        uint256 price;
    }

    mapping(address => mapping(uint256 => Listing)) public listings;

    event NFTListed(address indexed seller, address indexed nftAddress, uint256 indexed tokenId, uint256 price);
    event NFTCancelled(address indexed seller, address indexed nftAddress, uint256 indexed tokenId);
    event NFTSold(address indexed buyer, address indexed nftAddress, uint256 indexed tokenId, uint256 price);

    constructor() Ownable(msg.sender) {}

    // List of NFTs for sale
    function listNFT(address nftAddress_, uint256 tokenId_, uint256 price_) external nonReentrant {
        require(price_ > 0, "Price must be greater than zero");
        address owner = IERC721(nftAddress_).ownerOf(tokenId_);
        require(owner == msg.sender, "You are not the owner of this NFT");

        // List an NFT for sale
        Listing memory listing= Listing({
            seller: msg.sender,
            nftAddress: nftAddress_,
            tokenId: tokenId_,
            price: price_
        });
        listings[nftAddress_][tokenId_]= listing;
        emit NFTListed(msg.sender, nftAddress_, tokenId_, price_);
    }

    // Buy an NFT
    function buyNFT(address nftAddress_, uint256 tokenId_) external payable nonReentrant {
        Listing memory listing = listings[nftAddress_][tokenId_];
        require(listing.price > 0, "This NFT is not for sale");
        require(msg.value >= listing.price, "Insufficient funds to buy this NFT");

        // Remove the listing
        delete listings[nftAddress_][tokenId_];

        // Transfer the NFT to the buyer
        IERC721(nftAddress_).safeTransferFrom(listing.seller, msg.sender, tokenId_);
        
        // Transfer the payment to the seller
        (bool success,) = listing.seller.call{value: listing.price}("");
        require(success, "Failed to transfer payment to seller");

        emit NFTSold(msg.sender, nftAddress_, tokenId_, listing.price);
    }

    // cancel an NFT sale
    function cancelListing(address nftAddress_, uint256 tokenId_) external nonReentrant {
        Listing memory listing = listings[nftAddress_][tokenId_];
        require(listing.seller == msg.sender, "You are not the seller of this NFT");
        delete listings[nftAddress_][tokenId_];
        emit NFTCancelled(msg.sender, nftAddress_, tokenId_);
    }
}
