// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

library PriceConverter {

    error PriceConverter__StaleRound();
    error PriceConverter__StalePrice();
    error PriceConverter__PriceIsZero();
    error PriceConverter__RoundNotComplete();
    error PriceConverter__UnsupportDecimals();

    // NOTE: MAX_PRICE_AGE assumes ETH/USD heartbeat ~1 hour
    uint256 private constant MAX_PRICE_AGE = 2 hours;

    function getPrice(AggregatorV3Interface priceFeed) internal view returns (uint256) {
        
        (uint80 roundId, int256 price,, uint256 updatedAt, uint80 answeredInRound) = priceFeed.latestRoundData();

        uint8 decimals = priceFeed.decimals();

        if(decimals > 18) {
            revert PriceConverter__UnsupportDecimals();
        }

        if(updatedAt == 0) {
            revert PriceConverter__RoundNotComplete();
        }

        if(block.timestamp - updatedAt > MAX_PRICE_AGE) {
            revert PriceConverter__StalePrice();
        }

        if(price <= 0) {
            revert PriceConverter__PriceIsZero();
        }

        if(answeredInRound < roundId) { 
            revert PriceConverter__StaleRound();

        }
        
        return uint256(price) * (10 ** (18 - decimals));
    }

    function getConversionRate(uint256 ethAmount, AggregatorV3Interface priceFeed) internal view returns (uint256) {
        uint256 ethPrice = getPrice(priceFeed);
        uint256 ethAmountInUsd = (ethAmount * ethPrice) / 1e18;
        return ethAmountInUsd;
    }
}
