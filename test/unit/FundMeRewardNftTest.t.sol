// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test, console} from "forge-std/Test.sol";
import {FundMeRewardNft} from "src/FundMeRewardNft.sol";
import {FundMe} from "src/FundMe.sol";
import {DeployFundMe} from "script/DeployFundMe.s.sol";
import {NftTier} from "src/NftTier.sol";
import {HelperConfig} from "script/HelperConfig.s.sol";
import {IERC721Receiver} from "@openzeppelin/contracts/token/ERC721/IERC721Receiver.sol";

// Contract that implements IERC721Receiver to accept NFTs
contract NFTReceiver is IERC721Receiver {
    function onERC721Received(
        address,
        address,
        uint256,
        bytes calldata
    ) external pure override returns (bytes4) {
        return IERC721Receiver.onERC721Received.selector;
    }
}

contract FundMeRewardNftTest is Test {

    FundMeRewardNft public deployNftContract;
    DeployFundMe public deployer;
    FundMe public fundMe;
    address public user = makeAddr('user');
    HelperConfig public helperConfig;
    NFTReceiver public receiver;

    function setUp() public {
        deployer = new DeployFundMe();
        (fundMe, helperConfig) = deployer.run();
        deployNftContract = new FundMeRewardNft(address(fundMe));
        receiver = new NFTReceiver();
    }

    function test_TokenUriFunctionWillBeRevertWhenTokenIdIsZerroAddress() public {
        // Arrange
        uint256 tokenId = deployNftContract.getTokenCounter();

        vm.prank(user);
        vm.expectRevert(FundMeRewardNft.FundMeRewardNft__TokenIdDoesNotExist.selector);
        deployNftContract.tokenURI(tokenId);
    }

    function test__TokenUriFunctionWillReturnAValidTokenUriWhenInputCorrectTokenId() public {
        // Get the actual owner of the NFT contract (which should be the fundMe contract address)
        address nftOwner = deployNftContract.owner();

        // Mint an NFT to a contract that properly implements IERC721Receiver
        vm.prank(nftOwner);
        uint256 tokenId = deployNftContract.mintNft(address(receiver), NftTier.BRONZE);

        // Verify the NFT was minted properly by checking ownership
        assertEq(deployNftContract.ownerOf(tokenId), address(receiver));

        // Now test the tokenURI function with the correct tokenId
        vm.prank(user); // Any address can call tokenURI since it's a view function
        string memory tokenUri = deployNftContract.tokenURI(tokenId);

        // Assert that the token URI is not empty
        assertEq(bytes(tokenUri).length > 0, true);
        
        // Also assert that the token URI contains expected IPFS prefix
        string memory expectedUriPrefix = "ipfs://";
        string memory actualUriPrefix = _getUriPrefix(tokenUri);
        assertEq(expectedUriPrefix, actualUriPrefix);
    }

    function _getUriPrefix(string memory uri) private pure returns (string memory) {
        // Extract the first 7 characters which should be "ipfs://"
        bytes memory uriBytes = bytes(uri);
        if (uriBytes.length < 7) {
            return ""; // Return empty string if URI is too short
        }
        
        bytes memory prefix = new bytes(7);
        for (uint256 i = 0; i < 7; i++) {
            prefix[i] = uriBytes[i];
        }
        return string(prefix);
    }


}
