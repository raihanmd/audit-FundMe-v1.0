// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {FundMe} from "src/FundMe.sol";
import {Script, console} from "forge-std/Script.sol";
import {HelperConfig} from "script/HelperConfig.s.sol";
import {DevOpsTools} from "lib/foundry-devops/src/DevOpsTools.sol";
import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";

contract OpenCampaignFundMe is Script { 
    function openCampaignFundMe(address mostRecentlyDeployed, uint256 _fundraisingTarget, uint256 _deadlineTimeStamp) public {
        vm.startBroadcast();
        // Memanggil fungsi openCampaign pada kontrak FundMe yang sudah di-deploy [cite: 3]
        FundMe(payable(mostRecentlyDeployed)).openCampaign(_fundraisingTarget, _deadlineTimeStamp);
        vm.stopBroadcast();
        
        uint256 currentRound = FundMe(payable(mostRecentlyDeployed)).getCurrentRound();
        console.log("Campaign opened for Round:", currentRound);
        console.log("Target (USD):", _fundraisingTarget / 1e18);
        console.log("Deadline (Unix):", _deadlineTimeStamp);
    }

    function run() public {
        // 1. Ambil alamat deployment terakhir [cite: 5]
        address mostRecentlyDeployed = DevOpsTools.get_most_recent_deployment("FundMe", block.chainid);
        
        // 2. Baca input dari terminal menggunakan environment variables
        // vm.envOr(nama_var, default_value) digunakan agar script tidak error jika var tidak diisi 
        uint256 fundraisingTarget = vm.envOr("TARGET_USD", uint256(20)) * 1e18; // Konversi ke 18 desimal
        uint256 durationDays = vm.envOr("DURATION_DAYS", uint256(5)); // Default 7 hari
        uint256 deadlineTimeStamp = block.timestamp + (durationDays * 1 minutes);

        // 3. Eksekusi [cite: 5]
        openCampaignFundMe(mostRecentlyDeployed, fundraisingTarget, deadlineTimeStamp);
    }
}

contract FundFundMe is Script {
    function fundFundMe(address mostRecentlyDeployed, uint256 SEND_VALUE) public {
        vm.startBroadcast();
        // Mengirim ETH ke fungsi fund [cite: 6]
        FundMe(payable(mostRecentlyDeployed)).fund{value: SEND_VALUE}();
        vm.stopBroadcast();
        console.log("Funded with amount (wei):", SEND_VALUE);
    }

    function run() public {
        address mostRecentlyDeployed = DevOpsTools.get_most_recent_deployment("FundMe", block.chainid);
        
        // Membaca nilai ETH yang ingin dikirim (dalam wei) [cite: 1, 7]
        uint256 sendValue = vm.envOr("ETH_AMOUNT", uint256(0.01 ether));
        
        fundFundMe(mostRecentlyDeployed, sendValue);
    }
}

contract CloseCampaignFundMe is Script {
    function closeCampaignFundMe(address mostRecentlyDeployed) public {
        FundMe fundMe = FundMe(payable(mostRecentlyDeployed));// Ambil instance kontrak FundMe
        uint256 currentRound = fundMe.getCurrentRound();// Ambil ronde saat ini secara otomatis dari state kontrak
        
        vm.startBroadcast();
        // Menutup ronde yang sedang aktif
        fundMe.closeCampaign(currentRound);
        vm.stopBroadcast();
        
        console.log("Campaign closed automatically for active round:", currentRound);
    }

    function run() public {
        address mostRecentlyDeployed = DevOpsTools.get_most_recent_deployment("FundMe", block.chainid);
        closeCampaignFundMe(mostRecentlyDeployed);
    }
}

contract WithdrawFundMe is Script {
    function withdrawFundMe(address mostRecentlyDeployed) public {
        FundMe fundMe = FundMe(payable(mostRecentlyDeployed));
        
        // Asumsi: Owner ingin menarik dana dari ronde terbaru/saat ini
        uint256 currentRound = fundMe.getCurrentRound();
        
        vm.startBroadcast();
        fundMe.withdraw(currentRound);
        vm.stopBroadcast();
        
        console.log("Withdrawn funds automatically for round:", currentRound);
    }

    function run() public {
        address mostRecentlyDeployed = DevOpsTools.get_most_recent_deployment("FundMe", block.chainid);
        withdrawFundMe(mostRecentlyDeployed);
    }
}

contract ClaimRewardNftFundMe is Script {
    function claimRewardNftFundMe(address mostRecentlyDeployed, uint256 round) public {
        vm.startBroadcast();
        FundMe(payable(mostRecentlyDeployed)).claimRewardNft(round);
        vm.stopBroadcast();
        
        console.log("Claimed reward NFT for round:", round);
    }

    function run() public {
        address mostRecentlyDeployed = DevOpsTools.get_most_recent_deployment("FundMe", block.chainid);
        FundMe fundMe = FundMe(payable(mostRecentlyDeployed));// Ambil instance kontrak FundMe
        uint256 currentRound = fundMe.getCurrentRound();
        
        // Membaca ronde dari environment variable
        uint256 roundToClaim = vm.envOr("ROUND_TO_CLAIM", currentRound);
        
        claimRewardNftFundMe(mostRecentlyDeployed, roundToClaim);
    }
}