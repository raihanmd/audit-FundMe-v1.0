// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {PriceConverter} from "src/PriceConverter.sol";
import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

// 1. MOCK AGGREGATOR CUSTOM
// Dibuat agar kita bisa mengontrol nilai kembalian untuk mengetes setiap branch
contract MockPriceFeed {
    uint8 public decimals = 8;
    int256 public price = 2000e8;
    uint256 public updatedAt = 1;
    uint80 public roundId = 1;
    uint80 public answeredInRound = 1;

    function setMockValues(uint8 _decimals, int256 _price, uint256 _updatedAt, uint80 _roundId, uint80 _answeredInRound) public {
        decimals = _decimals;
        price = _price;
        updatedAt = _updatedAt;
        roundId = _roundId;
        answeredInRound = _answeredInRound;
    }

    function latestRoundData() external view returns (uint80, int256, uint256, uint256, uint80) {
        return (roundId, price, 0, updatedAt, answeredInRound);
    }
}

// 2. HARNESS CONTRACT
// Dibutuhkan untuk memanggil library internal di dalam test
contract PriceConverterHarness {
    function getPrice(AggregatorV3Interface priceFeed) public view returns (uint256) {
        return PriceConverter.getPrice(priceFeed);
    }

    function getConversionRate(uint256 ethAmount, AggregatorV3Interface priceFeed) public view returns (uint256) {
        return PriceConverter.getConversionRate(ethAmount, priceFeed);
    }
}

// 3. MAIN TEST CONTRACT
contract PriceConverterBranchTest is Test {
    PriceConverterHarness public harness;
    MockPriceFeed public mockFeed;

    function setUp() public {
        harness = new PriceConverterHarness();
        mockFeed = new MockPriceFeed();
    }

    // Branch 1: decimals > 18
    function test_PriceConverter_RevertOnUnsupportDecimals() public {
        mockFeed.setMockValues(19, 2000e8, block.timestamp, 1, 1);
        
        vm.expectRevert(PriceConverter.PriceConverter__UnsupportDecimals.selector);
        harness.getPrice(AggregatorV3Interface(address(mockFeed)));
    }

    // Branch 2: updatedAt == 0
    function test_PriceConverter_RevertOnRoundNotComplete() public {
        mockFeed.setMockValues(8, 2000e8, 0, 1, 1);
        
        vm.expectRevert(PriceConverter.PriceConverter__RoundNotComplete.selector);
        harness.getPrice(AggregatorV3Interface(address(mockFeed)));
    }

    // Branch 3: price <= 0
    function test_PriceConverter_RevertOnPriceIsZero() public {
        mockFeed.setMockValues(8, 0, block.timestamp, 1, 1);
        
        vm.expectRevert(PriceConverter.PriceConverter__PriceIsZero.selector);
        harness.getPrice(AggregatorV3Interface(address(mockFeed)));
    }

    // Branch 4: answeredInRound < roundId
    function test_PriceConverter_RevertOnStaleRound() public {
        // roundId = 2, answeredInRound = 1 (berarti data basi/stale)
        mockFeed.setMockValues(8, 2000e8, block.timestamp, 2, 1);
        
        vm.expectRevert(PriceConverter.PriceConverter__StaleRound.selector);
        harness.getPrice(AggregatorV3Interface(address(mockFeed)));
    }

    // Success Path: Menguji kalkulasi normal
    function test_PriceConverter_SuccessGetPrice() public {
        mockFeed.setMockValues(8, 2000e8, block.timestamp, 1, 1);
        
        // Expected: 2000 * 10^(18-8) = 2000 * 10^10 = 20000000000000
        uint256 expectedPrice = 2000e18 / 1e8 * 1e8; // Simplifikasi logika library
        uint256 actualPrice = harness.getPrice(AggregatorV3Interface(address(mockFeed)));
        
        assertEq(actualPrice, 2000e18);
    }

    function test_PriceConverter_SuccessGetConversionRate() public {
        mockFeed.setMockValues(8, 2000e8, block.timestamp, 1, 1);
        
        uint256 ethAmount = 1 ether;
        // 1 ETH * $2000 / ETH = $2000
        uint256 expectedUsd = 2000e18;
        uint256 actualUsd = harness.getConversionRate(ethAmount, AggregatorV3Interface(address(mockFeed)));
        
        assertEq(actualUsd, expectedUsd);
    }
}