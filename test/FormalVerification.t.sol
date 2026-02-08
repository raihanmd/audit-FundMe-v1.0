// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {FundMe} from "src/FundMe.sol";
import {MockV3Aggregator} from "@chainlink/contracts/src/v0.8/tests/MockV3Aggregator.sol";
import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";


contract FormalVerificationTest is Test{
    
    FundMe public fundMe;

    function setUp() public {
       MockV3Aggregator mockPriceFeed = new MockV3Aggregator(18, 2000e8);
        fundMe = new FundMe(AggregatorV3Interface(address(mockPriceFeed)));
        
        // Pastikan kampanye terbuka sebelum tes dimulai
        fundMe.openCampaign(1000e18, block.timestamp + 1 days);
    }


    function check_TotalFundsIntegrity(uint256 amount) public {
        vm.assume(amount >= 0.0025 ether && amount <= 100 ether);

        uint256 balanceBefore = address(fundMe).balance;
        fundMe.fund{value: amount}();

        assert(address(fundMe).balance == balanceBefore + amount);
    }

    function check_nonOwnerCantCallWithdraw(address caller) public {
        // Make sure the caller is not owner
        vm.assume(caller != fundMe.getOwner());

        //Make sure caller is not zero address
        vm.assume(caller != address(0));

        // Make sure the contract has some funds
        vm.deal(address(fundMe), 1 ether);

        // Trying to withdraw as non-owner should revert
        vm.prank(caller);

        try fundMe.withdraw(fundMe.getCurrentRound()) {
            assert(false); // Should not reach this line 
        } catch {
            assert(true); // Expected revert
        
        }
    }

    function check_nonOwnerCantCallOpenCampaign(address caller) public {
        // Make sure the caller is not owner
        vm.assume(caller != fundMe.getOwner());

        // Make sure caller is not zero address
        vm.assume(caller != address(0));

        // Trying to open campaign as non-owner should revert
        vm.prank(caller);

        try fundMe.openCampaign(1000e18, block.timestamp + 1 days) {
            assert(false); // Should not reach this line 
        } catch {
            assert(true); // Expected revert
        
        }
    }
}
