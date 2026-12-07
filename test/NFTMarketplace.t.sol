// SPDX-License-Identifier: Unlicense
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "../lib/openzeppelin-contracts/contracts/token/ERC721/ERC721.sol";

import "../src/NFTMarketplace.sol";

contract MockNFT is ERC721 {
    
    constructor() ERC721("MockNFT", "MNFT") {}

    function mint(address to, uint256 tokenId) external {
        _mint(to, tokenId);
    }
}

contract NFTMarketplaceTest is Test {

    NFTMarketplace marketplace;
    MockNFT mockNFT;
    address deployer = vm.addr(1);
    address user = vm.addr(2);
    uint256 tokenId = 0;

    function setUp() public {
        vm.startPrank(deployer);
        marketplace = new NFTMarketplace();
        mockNFT = new MockNFT();
        vm.stopPrank();
        vm.startPrank(user);
        mockNFT.mint(user, tokenId);
        vm.stopPrank();
    }

    function testMintNFT() public view {
        address owner = mockNFT.ownerOf(tokenId);
        assertEq(owner, user);
    }

    function testShouldRevertIfPriceIsZero() public {
        vm.startPrank(user);
        vm.expectRevert("Price must be greater than zero");
        marketplace.listNFT(address(mockNFT), tokenId, 0);
        vm.stopPrank();
    }

    function testShouldRevertIfNotOwner() public {
        vm.startPrank(user);
        address user2 = vm.addr(3);
        uint256 tokenId2 = 1;
        mockNFT.mint(user2, tokenId2);
        vm.expectRevert("You are not the owner of this NFT");
        marketplace.listNFT(address(mockNFT), tokenId2, 1);
        vm.stopPrank();
    }

    function testListNFT() public {
        vm.startPrank(user);
        (address sellerBefore, , , ) = marketplace.listings(address(mockNFT), tokenId);
        marketplace.listNFT(address(mockNFT), tokenId, 1);
        (address sellerAfter, , , ) = marketplace.listings(address(mockNFT), tokenId);
        assert(sellerAfter == user && sellerBefore == address(0));
        vm.stopPrank();
    }

    function testListShouldRevertIfNotOwner() public {
        vm.startPrank(user);
        (address sellerBefore, , , ) = marketplace.listings(address(mockNFT), tokenId);
        marketplace.listNFT(address(mockNFT), tokenId, 1);
        (address sellerAfter, , , ) = marketplace.listings(address(mockNFT), tokenId);
        assert(sellerAfter == user && sellerBefore == address(0));
        vm.stopPrank();

        address user2 = vm.addr(3);
        vm.startPrank(user2);
        vm.expectRevert("You are not the seller of this NFT");
        marketplace.cancelListing(address(mockNFT), tokenId);
        vm.stopPrank();
    }

    function testCancelListShouldWorkCorrectly() public {
        vm.startPrank(user);
        (address sellerBefore, , , ) = marketplace.listings(address(mockNFT), tokenId);
        marketplace.listNFT(address(mockNFT), tokenId, 1);
        (address sellerAfter, , , ) = marketplace.listings(address(mockNFT), tokenId);
        assert(sellerAfter == user && sellerBefore == address(0));

        marketplace.cancelListing(address(mockNFT), tokenId);
        (address sellerAfterCancel, , , ) = marketplace.listings(address(mockNFT), tokenId);
        assert(sellerAfterCancel == address(0));
        vm.stopPrank();
    }

    function testCanNotBuyUnlistedNFT() public {
        address user2 = vm.addr(3);
        vm.startPrank(user2);
        vm.expectRevert("This NFT is not for sale");
        marketplace.buyNFT(address(mockNFT), tokenId);
        vm.stopPrank();
    }

    function testCanNotBuyWithInsufficientFunds() public {
        vm.startPrank(user);
        uint256 price = 1e18;
        (address sellerBefore, , , ) = marketplace.listings(address(mockNFT), tokenId);
        marketplace.listNFT(address(mockNFT), tokenId, price);
        (address sellerAfter, , , ) = marketplace.listings(address(mockNFT), tokenId);
        assert(sellerAfter == user && sellerBefore == address(0));

        address user2 = vm.addr(3);
        vm.startPrank(user2);
        vm.deal(user2, price);
        vm.expectRevert("Insufficient funds to buy this NFT");
        marketplace.buyNFT{value: price - 1}(address(mockNFT), tokenId);
        vm.stopPrank();
    }

    function testShouldBuyNFTCorrectly() public {
        vm.startPrank(user);
        uint256 price = 1e18;
        (address sellerBefore, , , ) = marketplace.listings(address(mockNFT), tokenId);
        marketplace.listNFT(address(mockNFT), tokenId, price);
        (address sellerAfter, , , ) = marketplace.listings(address(mockNFT), tokenId);
        assert(sellerAfter == user && sellerBefore == address(0));
        mockNFT.approve(address(marketplace), tokenId); // Se tiene que aprobar al smart contract para que pueda transferir el NFT
        vm.stopPrank();

        address user2 = vm.addr(3);
        vm.startPrank(user2);
        vm.deal(user2, price);
        (address sellerBeforeBuy, , , ) = marketplace.listings(address(mockNFT), tokenId);
        marketplace.buyNFT{value: price}(address(mockNFT), tokenId);
        (address sellerAfterBuy, , , ) = marketplace.listings(address(mockNFT), tokenId);
        assert(sellerBeforeBuy == user && sellerAfterBuy == address(0));
        vm.stopPrank();
    }

    function testShouldBuyNFTTransferCorrectly() public {
        vm.startPrank(user);
        uint256 price = 1e18;
        (address sellerBefore, , , ) = marketplace.listings(address(mockNFT), tokenId);
        marketplace.listNFT(address(mockNFT), tokenId, price);
        (address sellerAfter, , , ) = marketplace.listings(address(mockNFT), tokenId);
        assert(sellerAfter == user && sellerBefore == address(0));
        mockNFT.approve(address(marketplace), tokenId); // Se tiene que aprobar al smart contract para que pueda transferir el NFT
        vm.stopPrank();

        address user2 = vm.addr(3);
        vm.startPrank(user2);
        vm.deal(user2, price);

        address ownerBeforeBuy = mockNFT.ownerOf(tokenId);
        (address sellerBeforeBuy, , , ) = marketplace.listings(address(mockNFT), tokenId);
        marketplace.buyNFT{value: price}(address(mockNFT), tokenId);
        (address sellerAfterBuy, , , ) = marketplace.listings(address(mockNFT), tokenId);
        assert(sellerBeforeBuy == user && sellerAfterBuy == address(0));

        address ownerAfterBuy = mockNFT.ownerOf(tokenId);
        assert(ownerBeforeBuy == user && ownerAfterBuy == user2);


        vm.stopPrank();
    }

    function testShouldBuyNFTReceiveToEtherCorrectly() public {
        vm.startPrank(user);
        uint256 price = 1e18;
        (address sellerBefore, , , ) = marketplace.listings(address(mockNFT), tokenId);
        marketplace.listNFT(address(mockNFT), tokenId, price);
        (address sellerAfter, , , ) = marketplace.listings(address(mockNFT), tokenId);
        assert(sellerAfter == user && sellerBefore == address(0));
        mockNFT.approve(address(marketplace), tokenId); // Se tiene que aprobar al smart contract para que pueda transferir el NFT
        vm.stopPrank();

        address user2 = vm.addr(3);
        vm.startPrank(user2);
        vm.deal(user2, price);

        uint256 balanceBeforeBuy = address(user).balance;
        marketplace.buyNFT{value: price}(address(mockNFT), tokenId);
        uint256 balanceAfterBuy = address(user).balance;
        assert(balanceAfterBuy == balanceBeforeBuy + price);

        vm.stopPrank();
    }
}