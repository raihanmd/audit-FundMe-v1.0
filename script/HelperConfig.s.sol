// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script} from "forge-std/Script.sol";
import {MockV3Aggregator} from "@chainlink/contracts/src/v0.8/tests/MockV3Aggregator.sol";

abstract contract CodeConstant {
    uint8 public constant DECIMALS = 8;
    int256 public constant INITIAL_ANSWER = 2000e8;

    // Chain IDs
    uint256 public constant SEPOLIA_CHAIN_ID = 11155111;
    uint256 public constant ZKSYNC_SEPOLIA_CHAIN_ID = 300;
    uint256 public constant LOCAL_CHAIN_ID = 31337;
}

contract HelperConfig is CodeConstant, Script {
    error HelperConfig__InvalidChainId(uint256 chainId);

    struct NetworkConfig {
        address priceFeed;
    }

    NetworkConfig private s_activeNetworkConfig;
    mapping(uint256 chainId => NetworkConfig) private s_networkConfigsByChainId;

    constructor() {
        s_networkConfigsByChainId[SEPOLIA_CHAIN_ID] = getSepoliaConfig();
        s_networkConfigsByChainId[ZKSYNC_SEPOLIA_CHAIN_ID] = getZkSyncSepoliaConfig();
    }

    function getCofigByChainId(uint256 chainId) public returns (NetworkConfig memory) {
        if (s_networkConfigsByChainId[chainId].priceFeed != address(0)) {
            return s_networkConfigsByChainId[chainId];
        } else if (chainId == LOCAL_CHAIN_ID) {
            return getOrCreateMockedConfig();
        } else {
            revert HelperConfig__InvalidChainId(chainId);
        }
    }

    function getSepoliaConfig() public pure returns (NetworkConfig memory) {
        return NetworkConfig({priceFeed: 0x694AA1769357215DE4FAC081bf1f309aDC325306});
    }

    function getZkSyncSepoliaConfig() public pure returns (NetworkConfig memory) {
        return NetworkConfig({priceFeed: 0xfEefF7c3fB57d18C5C6Cdd71e45D2D0b4F9377bF});
    }

    function getOrCreateMockedConfig() public returns (NetworkConfig memory) {
        if (s_activeNetworkConfig.priceFeed != address(0)) {
            return s_activeNetworkConfig;
        }

        vm.startBroadcast();
        MockV3Aggregator mockPriceFeed = new MockV3Aggregator(CodeConstant.DECIMALS, CodeConstant.INITIAL_ANSWER);
        vm.stopBroadcast();

        s_activeNetworkConfig = NetworkConfig({priceFeed: address(mockPriceFeed)});
        return s_activeNetworkConfig;
    }

    /* Getter Funtions*/

    function getNetworkConfigByChainId(uint256 chainId) public view returns (NetworkConfig memory) {
        return s_networkConfigsByChainId[chainId];
    }

    function getActiveNetwork() public view returns (NetworkConfig memory) {
        return s_activeNetworkConfig;
    }
}
