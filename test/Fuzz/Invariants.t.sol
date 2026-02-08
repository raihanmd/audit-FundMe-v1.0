// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {Handler} from "./Handler.t.sol";
import {FundMe} from "src/FundMe.sol";
import {DeployFundMe} from "script/DeployFundMe.s.sol";
import {StdInvariant} from "forge-std/StdInvariant.sol";
import {CampaignLifeCycle} from "src/CampaignLifeCycle.sol";

contract InvariantsFundMe is StdInvariant, Test {
    /* State Variables */
    FundMe public fundMe;
    Handler public handler;

    function setUp() public {
        DeployFundMe deployer = new DeployFundMe();
        (fundMe, ) = deployer.run();
        handler = new Handler(fundMe);

        // Register the handler contract for invariant testing
        targetContract(address(handler));
    }

    /* Invariant Functions */
    function invariant_TotalFundsEqualBalance() public view {
        assertEq(address(fundMe).balance, handler.totalExpectedBalance());
    }

    function invariant_ContractBalanceHaveToBeZeroAfterOwnerWithdraw() public view {
        if (fundMe.getRoundToCampignStatus(fundMe.getCurrentRound()) == CampaignLifeCycle.FINALIZED) {
            assertEq(address(fundMe).balance, 0);
        }
    }

    // Pastikan jika saldo kontrak > 0 dan status OPEN, dana tidak boleh berkurang
    function invariant_NoWithdrawalDuringOpenStatus() public view {
        uint256 currentRound = fundMe.getCurrentRound();
        if (fundMe.getRoundToCampignStatus(currentRound) == CampaignLifeCycle.OPEN) {
            assertEq(fundMe.getRoundToContractBalance(currentRound), handler.totalExpectedBalance());
        }
    }

    // Individual Contribution Integrity
    function invariant_IndividualContributionIntegrity() public view {
        uint256 currentRound = fundMe.getCurrentRound();

        // Only validate contribution integrity for rounds that have not been finalized
        // After finalization and withdrawal, individual contribution records remain as historical data
        // but the round's balance is reset, so they won't match anymore
        if (fundMe.getRoundToCampignStatus(currentRound) != CampaignLifeCycle.FINALIZED) {
            uint256 totalContributions = 0;
            uint256 fundersCount = fundMe.getFundersLengthByRound(currentRound);

            for (uint256 i = 0; i < fundersCount; i++) {
                address funder = fundMe.getRoundToFunderByIndexInRound(currentRound, i);
                uint256 contribution = fundMe.getRoundToAddressToAmountFunder(currentRound, funder);
                totalContributions += contribution;
            }

            // The sum of individual contributions should equal the round's stored balance
            // for rounds that are not yet finalized
            assertEq(totalContributions, fundMe.getRoundToContractBalance(currentRound));
        }
    }

    /* Invariant Baru: Ronde Tidak Boleh Berkurang (Monotonicity) */
    function invariant_RoundShouldOnlyIncrease() public view {
        // Ronde saat ini tidak boleh lebih kecil dari ronde yang pernah dicatat Handler [cite: 68]
        assertGe(fundMe.getCurrentRound(), handler.lastSeenRound());
    }


}