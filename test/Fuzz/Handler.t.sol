// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {FundMe} from "src/FundMe.sol";
import {CampaignLifeCycle} from "src/CampaignLifeCycle.sol";
import {PriceConverter} from "src/PriceConverter.sol";



contract Handler is Test {

    /* Type Declaration */
    using PriceConverter for uint256;

    /* State Variables */
    FundMe public fundMe;
    address public owner;

    // Ghost variables for tracking something
    uint256 public totalExpectedBalance;
    uint256 public timesFundCalled;

    // Make sense range
    uint256 public constant SEND_MINIMUM_ETH = 0.0025 ether;
    uint256 public constant MAX_FUND_AMOUNT = 100 ether;

    address[] public funders; // Untuk melacak siapa saja yang sudah menyumbang 
    mapping(address => bool) private hasFunded; // Untuk menghindari duplikasi di array funders
    uint256 public lastSeenRound; // melacak ronde terakhir untuk optimasi

    constructor(FundMe _fundMe) {
        fundMe = _fundMe;
        owner = fundMe.getOwner();
        lastSeenRound = fundMe.getCurrentRound();
    }

    /* Fuzzing Functions */
    function fund(uint256 amount, address addressSeed) public {
        // Amount to send must be at least SEND_MINIMUM_ETH and at most MAX_FUND_AMOUNT
        amount = bound(amount, SEND_MINIMUM_ETH, MAX_FUND_AMOUNT);

        // Diversifikasi Alamat (Biar donaturnya banyak orang berbeda)
        // addressSeed diberikan secara acak oleh fuzzer
        address sender = address(uint160(uint256(bound(int256(uint256(uint160(addressSeed))), int256(1), int256(100)))));

        // 4. Eksekusi
        vm.deal(sender, amount);
        vm.prank(sender);
        fundMe.fund{value: amount}();

        // 5. Update Catatan (Ghost Variables)
        totalExpectedBalance += amount;
        timesFundCalled++;

        // Update ronde terakhir yang terlihat
        lastSeenRound = fundMe.getCurrentRound();
    }

    function withdraw() public {
        uint256 currentRound = fundMe.getCurrentRound();

        // Now withdraw if the campaign is closed and has balance
        if(fundMe.getRoundToCampignStatus(currentRound) == CampaignLifeCycle.CLOSED) {
            // Only withdraw if there's a balance to withdraw
            if (fundMe.getRoundToContractBalance(currentRound) > 0) {
                uint256 beforeBalance = address(fundMe).balance;
                vm.prank(owner);
                fundMe.withdraw(currentRound);
                uint256 amounthWithdrawn = beforeBalance - address(fundMe).balance;
                totalExpectedBalance -= amounthWithdrawn;
            }
        }
    }

    function openCampaign() public {
        uint256 currentRound = fundMe.getCurrentRound();
             if(fundMe.getRoundToCampignStatus(currentRound) == CampaignLifeCycle.NOT_OPEN_YET || fundMe.getRoundToCampignStatus(currentRound) == CampaignLifeCycle.FINALIZED) {
            // Owner call openCampaign function
            vm.prank(owner);
            fundMe.openCampaign(1000e18, block.timestamp + 1 days);
        }
    }


    function closeCampaign() public {
        uint256 currentRound = fundMe.getCurrentRound();

        if(fundMe.getRoundToCampignStatus(currentRound) == CampaignLifeCycle.OPEN) {
            // Check if the conditions for closing are met (target reached OR deadline passed)
            uint256 target = fundMe.getRoundToFundraising(currentRound);
            uint256 deadline = fundMe.getRoundToDeadlineTimeStamp(currentRound);
            uint256 currentBalance = fundMe.getRoundToContractBalance(currentRound);

            // Use the same conversion method as the FundMe contract
            uint256 currentBalanceInUsd = currentBalance.getConversionRate(fundMe.getPriceFeed()); // This should match the price feed

            bool targetReached = currentBalanceInUsd >= target;
            bool deadlinePassed = block.timestamp >= deadline;

            if(targetReached || deadlinePassed) {
                vm.prank(owner);
                fundMe.closeCampaign(currentRound);
            }
        }
    }

    // Attacker or other people can call closeCampaign when the thrashold are meet and the campaign satus is OPEN
    function attackerOrOtherCanCallCloseCampaign(address attacker) public {
        uint256 currentRound = fundMe.getCurrentRound();
        uint256 attackerUint = uint256(uint160(attacker));
        attackerUint = bound(attackerUint, 1, type(uint160).max);
        attacker = address(uint160(attackerUint));

        if(fundMe.getRoundToCampignStatus(currentRound) == CampaignLifeCycle.OPEN) {
            // Check if the conditions for closing are met (target reached OR deadline passed)
            uint256 target = fundMe.getRoundToFundraising(currentRound);
            uint256 deadline = fundMe.getRoundToDeadlineTimeStamp(currentRound);
            uint256 currentBalance = fundMe.getRoundToContractBalance(currentRound);

            // Use the same conversion method as the FundMe contract
            uint256 currentBalanceInUsd = currentBalance.getConversionRate(fundMe.getPriceFeed()); // This should match the price feed

            bool targetReached = currentBalanceInUsd >= target;
            bool deadlinePassed = block.timestamp >= deadline;

            if(targetReached || deadlinePassed) {
                vm.prank(attacker);
                fundMe.closeCampaign(currentRound);
            }
        }

    }

    function claimRewardNft(address funder) public {
        uint256 currentRound = fundMe.getCurrentRound();
        uint256 funderUint = uint256(uint160(funder));
        funderUint = bound(funderUint, 1, type(uint160).max);
        funder = address(uint160(funderUint));

        if(fundMe.getRoundToCampignStatus(currentRound) != CampaignLifeCycle.NOT_OPEN_YET) {
            vm.prank(funder);
            fundMe.claimRewardNft(currentRound);
        }
    }

    function sendValueDirectly(uint256 amount, address addressSeed) public {
        amount = bound(amount, SEND_MINIMUM_ETH, MAX_FUND_AMOUNT); // [cite: 5, 6]
        address sender = address(uint160(uint256(bound(int256(uint256(uint160(addressSeed))), int256(1), int256(100))))); // [cite: 8]

        vm.deal(sender, amount);
        vm.prank(sender);

        // Ini akan memicu fungsi receive() atau fallback() di kontrak FundMe
        (bool success, ) = address(fundMe).call{value: amount}("");

        if(success) {
            totalExpectedBalance += amount; 
            timesFundCalled++;
        }

        lastSeenRound = fundMe.getCurrentRound();
    }

    function performUpkeep(bytes memory performData, address attacker) public {
 
    uint256 attackerUint = uint256(uint160(attacker));
    attackerUint = bound(attackerUint, 1, type(uint160).max);
    attacker = address(uint160(attackerUint));

    vm.prank(attacker);
    (bool upkeepNeeded, ) = fundMe.checkUpkeep(performData);
    
    if (upkeepNeeded) {
        fundMe.performUpkeep(performData);
        }
    }

    /* Attacker simulation Or Negeative Behavior Test */

    // attacker trying to call calimRewardNft using a  wrong campaign round
    function attackerClaimRewardNftUsingWrongRound(address attacker, uint256 round) public {
        uint256 attackerUnit = uint256(uint160(attacker));
        attackerUnit = bound(attackerUnit, 1, type(uint160).max);
        attacker = address(uint160(attackerUnit));

        round = bound(round, fundMe.getCurrentRound() + 1, 100);

        vm.prank(attacker);
        fundMe.claimRewardNft(round);
    }

    // Attacker trying to claimRewardNft without funding
    function attackerClaimRewardNftWithoutFunding(address attacker) public  {
        uint256 attackerUint = uint256(uint160(attacker));
        attackerUint = bound(attackerUint, 1, type(uint160).max);
        attacker = address(uint160(attackerUint));

        uint256 currentRound = fundMe.getCurrentRound();

        vm.prank(attacker);
        fundMe.claimRewardNft(currentRound);
    }

    // Attacker trying to withdraw - bounds the address to prevent invalid addresses
    function attackerWithdraw(address attacker) public {
        uint256 currentRound = fundMe.getCurrentRound();
        uint256 attackerUint = uint256(uint160(attacker));
        attackerUint = bound(attackerUint, 1, type(uint160).max);
        attacker = address(uint160(attackerUint));

        // aattacker trying to withdraw        
        vm.prank(attacker);
        fundMe.withdraw(currentRound);
    }

    // Attacker trying to fund when campaign status is not OPEN
    function attackerFundWhenCampaignNotOpen(address attacker, uint256 amount) public {
        uint256 attackerUint = uint256(uint160(attacker));
        attackerUint = bound(attackerUint, 1, type(uint160).max);
        attacker = address(uint160(attackerUint));
        amount = bound(amount, SEND_MINIMUM_ETH, MAX_FUND_AMOUNT);

        vm.deal(attacker, amount);
        vm.prank(attacker);
        fundMe.fund{value: amount}();
        
        totalExpectedBalance += amount;
        timesFundCalled++;
          
    }

    // Attacker trying to open campaign
    function attackerOpenCampaign(address attacker) public {
        uint256 attackerUint = uint256(uint160(attacker));
        attackerUint = bound(attackerUint, 1, type(uint160).max);
        attacker = address(uint160(attackerUint));

        vm.prank(attacker);
        fundMe.openCampaign(1000e18, block.timestamp + 1 days);
    }

    function withdrawBeforeDeadlineAndTargetReached() public {
        uint256 currentRound = fundMe.getCurrentRound();
        if(fundMe.getRoundToCampignStatus(currentRound) == CampaignLifeCycle.OPEN) {
            uint256 beforeBalance = address(fundMe).balance;
            // This should fail because the campaign is still open, so no balance should be reduced
            vm.prank(owner);  
            try fundMe.withdraw(currentRound) {
                // If withdraw does not revert, we need to adjust the expected balance
                uint256 amounthWithdrawn = beforeBalance - address(fundMe).balance;
                totalExpectedBalance -= amounthWithdrawn;
            } catch {
                // Expected to revert, do nothing
            }
        }
    }

    // Attacker Cannot call CloseCampaign When AnyThreshold NotMeet
    function attackerCantCallCloseCampaignWhenAnyThresholdNotMeet(address attacker) public {
        uint256 currentRound = fundMe.getCurrentRound();
        uint256 attackerUint = uint256(uint160(attacker));
        attackerUint = bound(attackerUint, 1, type(uint160).max);
        attacker = address(uint160(attackerUint));

            uint256 target = fundMe.getRoundToFundraising(currentRound);
            uint256 deadline = fundMe.getRoundToDeadlineTimeStamp(currentRound);
            uint256 currentBalance = fundMe.getRoundToContractBalance(currentRound);

            // Use the same conversion method as the FundMe contract
            uint256 currentBalanceInUsd = currentBalance.getConversionRate(fundMe.getPriceFeed()); // This should match the price feed

            bool targetReached = currentBalanceInUsd < target;
            bool deadlinePassed = block.timestamp < deadline;

            if(targetReached && deadlinePassed) {
                vm.prank(attacker);
                fundMe.closeCampaign(fundMe.getCurrentRound());
            }
    }

    // attacker Cannot call CloseCampaign When campaign is not OPEN
    function attackerCannotCallCloseCampaignWhenCampaignNotOpen(address attacker) public {
        uint256 currentRound = fundMe.getCurrentRound();
        uint256 attackerUint = uint256(uint160(attacker));
        attackerUint = bound(attackerUint, 1, type(uint160).max);
        attacker = address(uint160(attackerUint));

        vm.prank(attacker);
        fundMe.closeCampaign(currentRound);

    }

    // Owner Can't call closeCampaign When AnyThreshold NotMet and
    function ownerCantCallCloseCampaignWhenAnyThresholdNotMet() public {
       uint256 currentRound = fundMe.getCurrentRound();

            uint256 target = fundMe.getRoundToFundraising(currentRound);
            uint256 deadline = fundMe.getRoundToDeadlineTimeStamp(currentRound);
            uint256 currentBalance = fundMe.getRoundToContractBalance(currentRound);

            // Use the same conversion method as the FundMe contract
            uint256 currentBalanceInUsd = currentBalance.getConversionRate(fundMe.getPriceFeed()); // This should match the price feed

            bool targetReached = currentBalanceInUsd < target;
            bool deadlinePassed = block.timestamp < deadline;

            if(targetReached && deadlinePassed) {
                vm.prank(owner);
                fundMe.closeCampaign(fundMe.getCurrentRound());
            }
    }

    // Attacker call closeCampaign using a random campaign round
    function attackerCloseRandomRoundCampaign(address attacker, uint256 round) public  {
        uint256 attackerUint = uint256(uint160(attacker));
        attackerUint = bound(attackerUint, 1, type(uint160).max);
        attacker = address(uint160(attackerUint));

        round = bound(round, fundMe.getCurrentRound() + 1, 100);

        vm.prank(attacker);
        fundMe.closeCampaign(round);
    }


}