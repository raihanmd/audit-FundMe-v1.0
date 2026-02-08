// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test, console} from "forge-std/Test.sol";
import {FundMe} from "src/FundMe.sol";
import {DeployFundMe} from "script/DeployFundMe.s.sol";
import {HelperConfig} from "script/HelperConfig.s.sol";
import {FundFundMe, OpenCampaignFundMe, CloseCampaignFundMe, WithdrawFundMe} from "script/Interaction.s.sol";
import {MockV3Aggregator} from "@chainlink/contracts/src/v0.8/tests/MockV3Aggregator.sol";
import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

contract FundMeIntegrationTest is Test {
    FundMe fundMe;
    HelperConfig helperConfig;
    address public PRICE_FEED;

    uint256 public constant FUNDING_AMOUNT = 0.1 ether;
    uint256 public constant FUNDRAISING_TARGET = 1e18; // 1 USD
    uint256 duration = 1 hours;
    uint256 public DEADLINE_TIMESTAMP = block.timestamp + duration;

    function setUp() external {
        DeployFundMe deployer = new DeployFundMe();
        (fundMe, helperConfig) = deployer.run();
        PRICE_FEED = helperConfig.getCofigByChainId(block.chainid).priceFeed;
    }

    function test__IntegrationFundMeFullFlow() public {
        // Open Campaign
        OpenCampaignFundMe openCampaignScript = new OpenCampaignFundMe();
        openCampaignScript.openCampaignFundMe(address(fundMe), FUNDRAISING_TARGET, DEADLINE_TIMESTAMP);

        // Fund
        FundFundMe fundFundMeScript = new FundFundMe();
        fundFundMeScript.fundFundMe(address(fundMe), FUNDING_AMOUNT);

        // Deadline passed simulation
        vm.warp(DEADLINE_TIMESTAMP + 1);

        // Close Campaign
        CloseCampaignFundMe closeCampaignScript = new CloseCampaignFundMe();
        closeCampaignScript.closeCampaignFundMe(address(fundMe));

        // Withdraw Funds
        WithdrawFundMe withdrawScript = new WithdrawFundMe();
        withdrawScript.withdrawFundMe(address(fundMe));

    }
}

