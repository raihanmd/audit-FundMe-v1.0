// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {FundMe} from "src/FundMe.sol";
import {NftTier} from "src/NftTier.sol";

contract FundMeRewardNft is ERC721, Ownable {

    // Type Declarations

    // Custome Errors
    error FundMeRewardNft__TokenIdDoesNotExist();

    // State Variables
    uint256 private s_tokenCounter;
    mapping(uint256 tokenId => NftTier tier) private s_tokenIdToTier;
    mapping(NftTier tier => string tokenURI) private s_tierToTokenURI;

    constructor(address fundMe_) ERC721("FundMe Reward Nft", "FRN") Ownable(fundMe_) {
        s_tokenCounter = 0;
        s_tierToTokenURI[NftTier.BRONZE] = "ipfs://bafkreic5pljvts7y3glkagab62vutylxwvth5tezeyue5gkb6z6zs3qkfa";
        s_tierToTokenURI[NftTier.SILVER] = "ipfs://bafkreianuyopv53yj4fowckzasl64c3wse36ty4dvydw42gjsp4xzddyg4";
        s_tierToTokenURI[NftTier.GOLD] = "ipfs://bafkreiggycx4dbt5pxqhgop7mqm7xfwmdb3j6qmata4jh3jhmcrx2rfsty";
    }

    function mintNft(address to, NftTier tier) public onlyOwner returns (uint256) {
        uint256 tokenId = s_tokenCounter;
        s_tokenIdToTier[s_tokenCounter] = tier;
        _safeMint(to, s_tokenCounter);
        s_tokenCounter++;
        return tokenId;
    }

    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        if (_ownerOf(tokenId) == address(0)) {
            revert FundMeRewardNft__TokenIdDoesNotExist();
        }
            return s_tierToTokenURI[s_tokenIdToTier[tokenId]];
    }

    function setTierUri(NftTier tier, string memory uri) public onlyOwner {
        s_tierToTokenURI[tier] = uri;
    }

    function getTokenCounter() public view returns (uint256) {
        return s_tokenCounter;
    }
    
}

// https://gateway.pinata.cloud/ipfs/bafkreiba5gmegdmuqjzxjlpz2ue4zzfntx44u6fntqo7lqxi7bmt2w4zcq
//pfs://bafkreibocribsdyf63cmpzxbl4nyrlntq4rcal6qaj5djr3mbzl7h5wc7m

//bafkreiba5gmegdmuqjzxjlpz2ue4zzfntx44u6fntqo7lqxi7bmt2w4zcq

//https://gateway.pinata.cloud/ipfs/bafkreiggycx4dbt5pxqhgop7mqm7xfwmdb3j6qmata4jh3jhmcrx2rfsty
