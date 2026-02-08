// Layout of Contract:
// version
// imports
// errors
// interfaces, libraries, contracts
// Type declarations
// State variables
// Events
// Modifiers
// Functions

// Layout of Functions:
// constructor
// receive function (if exists)
// fallback function (if exists)
// external
// public
// internal
// private
// internal & private view & pure functions
// external & public view & pure functions

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {NftTier} from "src/NftTier.sol";
import {PriceConverter} from "src/PriceConverter.sol";
import {FundMeRewardNft} from "src/FundMeRewardNft.sol";
import {CampaignLifeCycle} from "src/CampaignLifeCycle.sol";
import {CampaignClosedReason} from "src/CampaignClosedReason.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {AggregatorV3Interface} from "@chainlink/contracts/src/v0.8/shared/interfaces/AggregatorV3Interface.sol";
import {AutomationCompatibleInterface} from "@chainlink/contracts/src/v0.8/automation/interfaces/AutomationCompatibleInterface.sol";

contract FundMe is ReentrancyGuard, AutomationCompatibleInterface {

    /* Type Declarations */
    using PriceConverter for uint256;

    /* Custome Errors */
    error FundMe__NotOwner();
    error FundMe__WithdrawFailed();
    error FundMe__NotEnoughFunds();
    error FundMe__UpkeepNotNeeded();
    error FundMe__CampaignIsNotOpenYet();
    error FundMe__InvalidRoundCampaign();
    error FundMe__ZeroAddressNotAllowed();
    error FundMe__CampaignStatusMustBeOpen();
    error FundMe__CampaignAlreadyFinalized();
    error FundMe__YouHaveToFinishCurrentRound();
    error FundMe__RoundCampaignStatusMustBeClosed();
    error FundMe__ContractDoesntAchiveAnyThrashold();
    error FundMe__FundraisingTargetMustBeMoreThanZero();
    error FundMe__DeadlineTimeStampMustBeBiggerThanNow();
    error FundMe__BalanceHaveToAtLeastEqualBronzeThreshold();
    
    /* State Variables  */
    uint256 private s_currentRound;
    address private immutable i_owner;
    AggregatorV3Interface private s_priceFeed;
    uint256 private constant MINIMUM_USD = 5e18;

    mapping(uint256 currentRound => address[] funders) private s_roundToFunders;
    mapping(uint256 currentRound => uint256 balanceContract) private s_roundToContractBalance;
    mapping(uint256 currentRound => uint256 fundraisingTarget) private s_roundToFundraisingTarget;
    mapping(uint256 currentRound => uint256 deadlineTimeStamp) private s_roundToDeadlineTimeStamp;
    mapping(uint256 currentRound => CampaignLifeCycle campaingnStatus) private s_roundToCampignStatus;
    mapping(uint256 currentRound => mapping(address funder => uint256 amountEth)) private s_roundToAddressToAmountFunder;
    mapping(uint256 currentRound => mapping(address funder => mapping(NftTier tier => bool hasTier))) private s_hasMintedTier;
    
    // Contracts NFT tier
    FundMeRewardNft private s_fundMeRewardNft;

    // Threshold for each tier
    uint256 private constant GOLD_THRESHOLD = 1000e18;
    uint256 private constant BRONZE_THRESHOLD = 50e18;
    uint256 private constant SILVER_THRESHOLD = 200e18;

    /* Events  */
    event CampaignClosed(uint256 indexed roundCampaign, CampaignClosedReason indexed reason);
    event RewardNftMinted(address indexed to, uint256 tokenId, NftTier tier);
    event Funded(uint256 indexed round, address indexed funder, uint256 ethAmount, uint256 usdAmount);
    event WithdrawExecuted(uint256 indexed round, uint256 amount, address indexed owner);
    event CampaignOpened(uint256 indexed round, uint256 fundraisingTarget, uint256 deadline);
    event CampaignFinalized(uint256 indexed round, uint256 amount);

    /* Modifiers */
    modifier onlyOwner() {
        if (msg.sender != i_owner) {
            revert FundMe__NotOwner();
        }
        _;
    }


    /* Functions */
    constructor(AggregatorV3Interface priceFeed) {

        if (address(priceFeed) == address(0)) {
            revert FundMe__ZeroAddressNotAllowed();
        }
        
        i_owner = msg.sender;
        s_priceFeed = AggregatorV3Interface(priceFeed);
        s_fundMeRewardNft = new FundMeRewardNft(address(this));
        s_roundToCampignStatus[s_currentRound] = CampaignLifeCycle.NOT_OPEN_YET;
    }

    receive() external payable {
        fund();
    }

    fallback() external payable {
        fund();
    }



    function checkUpkeep(bytes calldata /*checkData*/) public view override returns (bool upkeepNeeded, bytes memory /*performData*/) {
        bool isCampaignOpen = s_roundToCampignStatus[s_currentRound] == CampaignLifeCycle.OPEN;
        bool fundraisingTargetReached = s_roundToContractBalance[s_currentRound].getConversionRate(s_priceFeed) >= s_roundToFundraisingTarget[s_currentRound];
        bool deadlineTimeStampPassed = block.timestamp >= s_roundToDeadlineTimeStamp[s_currentRound];
        upkeepNeeded = (isCampaignOpen && (fundraisingTargetReached || deadlineTimeStampPassed));
        return (upkeepNeeded, "");
    }


    function performUpkeep(bytes calldata performData) external override {
        (bool upKeepNeeded, ) = checkUpkeep(performData); 

        if(!upKeepNeeded) {
            revert FundMe__UpkeepNotNeeded();
        }

        closeCampaign(s_currentRound);
    }


    function fund() public payable {
        uint256 currentRound = s_currentRound;
        
        // Check FINALIZED state
        if (s_roundToCampignStatus[currentRound] != CampaignLifeCycle.OPEN) {
            revert FundMe__CampaignStatusMustBeOpen();
        }

        uint256 usdAmount = msg.value.getConversionRate(s_priceFeed);

        if (usdAmount  < MINIMUM_USD) {
            revert FundMe__NotEnoughFunds();
        }
        
        // ✅ GAS OPTIMIZATION: Check if first time funding
        if(s_roundToAddressToAmountFunder[currentRound][msg.sender] == 0) {
            s_roundToFunders[currentRound].push(msg.sender);
        }
        
        s_roundToAddressToAmountFunder[currentRound][msg.sender] += msg.value;
        s_roundToContractBalance[currentRound] += msg.value;

        emit Funded(currentRound, msg.sender, msg.value, usdAmount);
    }

    // ================ Withdraw Function ================

    function withdraw(uint256 roundCampaign) public onlyOwner nonReentrant {

        if(roundCampaign > s_currentRound) {
            revert FundMe__InvalidRoundCampaign();
        }
        
        if (s_roundToCampignStatus[roundCampaign] != CampaignLifeCycle.CLOSED) {
            revert FundMe__RoundCampaignStatusMustBeClosed();
        }

        uint256 balanceContract = s_roundToContractBalance[roundCampaign];
        
        // Handle zero balance case
        if (balanceContract == 0) {
            s_roundToCampignStatus[roundCampaign] = CampaignLifeCycle.FINALIZED;
            emit CampaignFinalized(roundCampaign, 0);
            return;
        }

        s_roundToCampignStatus[roundCampaign] = CampaignLifeCycle.FINALIZED;
        s_roundToContractBalance[roundCampaign] = 0;

        // Transfer ETH 
        (bool success, ) = payable(i_owner).call{value: balanceContract}("");
        if (!success) {
            revert FundMe__WithdrawFailed();
        }
        
        emit WithdrawExecuted(roundCampaign, balanceContract, msg.sender);
    }

   

    // ================ Other Functions (Updated) ================

    function openCampaign(uint256 _fundraisingTarget, uint256 _deadlineTimeStamp) public onlyOwner {
        // ✅ FIX: Add input validation
        if (_fundraisingTarget == 0) { 
            revert FundMe__FundraisingTargetMustBeMoreThanZero(); 
        }
        if (_deadlineTimeStamp <= block.timestamp) { 
            revert FundMe__DeadlineTimeStampMustBeBiggerThanNow(); 
        }
        
        // Check FINALIZED state
        CampaignLifeCycle currentStatus = s_roundToCampignStatus[s_currentRound];
        if (currentStatus != CampaignLifeCycle.FINALIZED && currentStatus != CampaignLifeCycle.NOT_OPEN_YET) {
            revert FundMe__YouHaveToFinishCurrentRound();
        }

        s_currentRound++;
        s_roundToFundraisingTarget[s_currentRound] = _fundraisingTarget;
        s_roundToDeadlineTimeStamp[s_currentRound] = _deadlineTimeStamp;
        s_roundToCampignStatus[s_currentRound] = CampaignLifeCycle.OPEN;
        
        emit CampaignOpened(s_currentRound, _fundraisingTarget, _deadlineTimeStamp);
    }


    function closeCampaign(uint256 roundCampaign) public {
        if(roundCampaign != s_currentRound) {
            revert FundMe__InvalidRoundCampaign();
        }

        if(s_roundToCampignStatus[s_currentRound] != CampaignLifeCycle.OPEN) {
            revert FundMe__CampaignStatusMustBeOpen(); 
        }

        uint256 fundMeContrcatBalanceInUsd = s_roundToContractBalance[roundCampaign].getConversionRate(s_priceFeed); 
        
        // Validasi apakah syarat penutupan sudah terpenuhi
        bool targetReached = fundMeContrcatBalanceInUsd >= s_roundToFundraisingTarget[roundCampaign]; 
        bool deadlinePassed = block.timestamp >= s_roundToDeadlineTimeStamp[roundCampaign];

        if(!targetReached && !deadlinePassed) {
            revert FundMe__ContractDoesntAchiveAnyThrashold();
        }

        // Set status CLOSED satu kali saja
        s_roundToCampignStatus[roundCampaign] = CampaignLifeCycle.CLOSED;

        // Logika penentuan reason yang saling eksklusif
        if(targetReached && deadlinePassed) {
            emit CampaignClosed(roundCampaign, CampaignClosedReason.BOTH_THRASHOLD_REACHED); 
        } else if(targetReached) {
            emit CampaignClosed(roundCampaign, CampaignClosedReason.TARGET_REACHED); 
        } else {
            emit CampaignClosed(roundCampaign, CampaignClosedReason.DEADLINE_PASSED); 
        }
    }

    function claimRewardNft(uint256 roundCampaign) public {
        // Check FINALIZED state - BISA claim saat FINALIZED sesuai permintaan
        if (roundCampaign > s_currentRound) {
            revert FundMe__InvalidRoundCampaign();
        }

        // Bisa claim saat OPEN, CLOSED, atau FINALIZED
        CampaignLifeCycle status = s_roundToCampignStatus[roundCampaign];
        if (status == CampaignLifeCycle.NOT_OPEN_YET) {
            revert FundMe__CampaignIsNotOpenYet();
        }

        uint256 totalFundedEth = s_roundToAddressToAmountFunder[roundCampaign][msg.sender];
        uint256 totalFundedUsd = totalFundedEth.getConversionRate(s_priceFeed);

        if (totalFundedUsd < BRONZE_THRESHOLD) {
            revert FundMe__BalanceHaveToAtLeastEqualBronzeThreshold();
        }
        
        // BRONZE Tier
        if (totalFundedUsd >= BRONZE_THRESHOLD && !s_hasMintedTier[roundCampaign][msg.sender][NftTier.BRONZE]) {
            s_hasMintedTier[roundCampaign][msg.sender][NftTier.BRONZE] = true;
            uint256 tokenId = s_fundMeRewardNft.mintNft(msg.sender, NftTier.BRONZE);
            emit RewardNftMinted(msg.sender, tokenId, NftTier.BRONZE);
        }

        // SILVER Tier
        if (totalFundedUsd >= SILVER_THRESHOLD && !s_hasMintedTier[roundCampaign][msg.sender][NftTier.SILVER]) {
            s_hasMintedTier[roundCampaign][msg.sender][NftTier.SILVER] = true;
            uint256 tokenId = s_fundMeRewardNft.mintNft(msg.sender, NftTier.SILVER);
            emit RewardNftMinted(msg.sender, tokenId, NftTier.SILVER);
        }

        // GOLD Tier
        if (totalFundedUsd >= GOLD_THRESHOLD && !s_hasMintedTier[roundCampaign][msg.sender][NftTier.GOLD]) {
            s_hasMintedTier[roundCampaign][msg.sender][NftTier.GOLD] = true;
            uint256 tokenId = s_fundMeRewardNft.mintNft(msg.sender, NftTier.GOLD);
            emit RewardNftMinted(msg.sender, tokenId, NftTier.GOLD);
        }
    }

    /** * @dev Mengembalikan informasi detail progres kampanye ronde saat ini.
    * @return currentBalanceUsd Dana yang sudah terkumpul dalam USD.
    * @return targetUsd Target penggalangan dana dalam USD.
    * @return timeLeft Sisa waktu dalam detik (0 jika sudah lewat).
    * @return status Status kampanye saat ini.
    */
    function getCampaignProgress(uint256 roundCampaign) public view returns (
            uint256 currentBalanceUsd, 
            uint256 targetUsd, 
            uint256 timeLeft, 
            CampaignLifeCycle status
        ) 
    {
        if(roundCampaign > s_currentRound) {
            revert FundMe__InvalidRoundCampaign();
        }

        uint256 round = roundCampaign; 
        status = s_roundToCampignStatus[round];
        targetUsd = s_roundToFundraisingTarget[round]; 
        
        // Konversi saldo ETH saat ini ke USD
        currentBalanceUsd = s_roundToContractBalance[round].getConversionRate(s_priceFeed); 

        // Hitung sisa waktu
        uint256 deadline = s_roundToDeadlineTimeStamp[round]; 
        if (block.timestamp >= deadline) {
            timeLeft = 0;
        } else {
            timeLeft = deadline - block.timestamp;
        }
    }

    // ================ Getters ================

    function getMinimumUsd() public pure returns (uint256) {
        return MINIMUM_USD;
    }

    function getFundersLengthByRound(uint256 round) public view returns (uint256) {
        return s_roundToFunders[round].length;
    }

    function getOwner() public view returns (address) {
        return i_owner;
    }

    function getPriceFeed() public view returns (AggregatorV3Interface) {
        return s_priceFeed;
    }

    function getFundMeRewardNft() public view returns (FundMeRewardNft) {
        return s_fundMeRewardNft;
    }

    function getCurrentRound() public view returns (uint256) {
        return s_currentRound;
    }

    function getRoundToAddressToAmountFunder(uint256 round, address funder) public view returns (uint256) {
        return s_roundToAddressToAmountFunder[round][funder];
    }

    function getHasFunderMintedTier(uint256 round, address funder, NftTier tier) public view returns (bool) {
        return s_hasMintedTier[round][funder][tier];
    }

    function getRoundToCampignStatus(uint256 currentRound) public view returns (CampaignLifeCycle) {
        return s_roundToCampignStatus[currentRound];
    }

    function getRoundToFundraising(uint256 currentRound) public view returns (uint256) {
        return s_roundToFundraisingTarget[currentRound];
    }


    function getRoundToDeadlineTimeStamp(uint256 currentRound) public view returns (uint256) {
        return s_roundToDeadlineTimeStamp[currentRound];
    }

    function getRoundToContractBalance(uint256 currentRound) public view returns (uint256) {
        return s_roundToContractBalance[currentRound];
    }

    function getRoundToFunderByIndexInRound(uint256 round, uint256 index) public view returns (address) {
        return s_roundToFunders[round][index];
    }
   
}