// SPDX-License-Idnetifier: MIT
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {HelperConfig, CodeConstant} from "script/HelperConfig.s.sol";
import {DeployFundMe} from "script/DeployFundMe.s.sol";

contract HelperConfigTest is CodeConstant, Test {
    /* State Varaibles */
    HelperConfig public helperConfig;
    DeployFundMe public deployer;
    address public user = makeAddr("user");

    function setUp() public {
        deployer = new DeployFundMe();
        (, helperConfig) = deployer.run();
    }

    function test_GetConfigByChainIdFunctionWillBeRevertWhenChainIsIsWrong() public {
        // Arrange
        uint256 invalidId = 0;

        // Act & Assert
        vm.prank(user);
        vm.expectRevert(abi.encodeWithSelector(HelperConfig.HelperConfig__InvalidChainId.selector, invalidId));
        helperConfig.getCofigByChainId(invalidId);
    }

    function test__GetConfigByChainIdWillReturnPriceFeedWhenPriceFeedOfChainIdAddressIsNotZero() public {
        // Act
        vm.prank(user);
        helperConfig.getCofigByChainId(CodeConstant.SEPOLIA_CHAIN_ID);

        // Assert
        assertEq(
            helperConfig.getNetworkConfigByChainId(CodeConstant.SEPOLIA_CHAIN_ID).priceFeed,
            helperConfig.getSepoliaConfig().priceFeed
        );
    }

    function test__GetConfigByChainIdWillReturnPriceFeedForZksyncChainId() public {
        // Act
        vm.prank(user);
        helperConfig.getCofigByChainId(CodeConstant.ZKSYNC_SEPOLIA_CHAIN_ID);

        // Assert
        assertEq(
            helperConfig.getNetworkConfigByChainId(CodeConstant.ZKSYNC_SEPOLIA_CHAIN_ID).priceFeed,
            helperConfig.getZkSyncSepoliaConfig().priceFeed
        );
    }

    function test__GetConfigByChainIdWillReturnMockNetWorkConfig() public {
        // Act

        helperConfig.getCofigByChainId(CodeConstant.LOCAL_CHAIN_ID);

        assertEq(helperConfig.getActiveNetwork().priceFeed, helperConfig.getOrCreateMockedConfig().priceFeed);
    }
}
