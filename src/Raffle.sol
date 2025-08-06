// Layout of the contract file:
// version
// imports
// errors
// interfaces, libraries, contract

// Inside Contract:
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
// view & pure functions

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";
import {AutomationCompatibleInterface} from "@chainlink/contracts/src/v0.8/automation/interfaces/AutomationCompatibleInterface.sol";

/**
 * @title A sample Raffle contract
 * @author Yashrajsinh Jadeja
 * @notice This is for creating sample Raffle
 * @dev Implemented Chinlink VRFv2
 */
contract Raffle is VRFConsumerBaseV2Plus, AutomationCompatibleInterface {
    ////////////////////////////////////
    /////                          /////
    /////      Custom Errors       /////
    /////                          /////
    ////////////////////////////////////
    error Raffle__NotSentExactETHToEnterRaffle();
    error Raffle__NoOneHadEnteredRaffle();
    error Raffle__NotEnoughTimeHasPassed();
    error Raffle__TransferFailed();
    error Raffle__RaffleNotOpen();
    error Raffle__UpkeepNeededFalse(uint256 currentBalance, uint256 playersEntered, RaffleState raffleState);

    //////////////////////////////////////
    /////                            /////
    /////      Type Declarations     /////
    /////                            /////
    //////////////////////////////////////
    enum RaffleState {
        OPEN, // 0
        CALCULATING // 1
    }

    ////////////////////////////////////
    /////                          /////
    /////      State Variables     /////
    /////                          /////
    ////////////////////////////////////
    uint256 private immutable i_entranceFee;
    address private immutable i_owner;
    uint256 private immutable i_interval;
    uint256 private immutable i_subscriptionId;
    bytes32 private immutable i_keyHash;
    uint32 private immutable i_callbackGasLimit;
    uint16 private constant REQUEST_CONFIRMATIONS = 3;
    uint16 private constant NUM_WORDS = 1;
    address payable[] private s_players;
    uint256 private s_lastTimeStamp;
    address private s_recentWinner;
    RaffleState private s_raffleState;

    ////////////////////////////////////
    /////                          /////
    /////          Events          /////
    /////                          /////
    ////////////////////////////////////
    event RaffleEntered(address indexed player);
    event WinnerPicked(address indexed winner);
    event RequestedRaffleWinner(uint256 indexed requestId);

    ////////////////////////////////////
    /////                          /////
    /////         modifiers        /////
    /////                          /////
    ////////////////////////////////////
    modifier hasPlayersEntered() {
        if (s_players.length == 0) {
            revert Raffle__NoOneHadEnteredRaffle();
        }
        _;
    }

    modifier RaffleOpen() {
        if (s_raffleState != RaffleState.OPEN) {
            revert Raffle__RaffleNotOpen();
        }
        _;
    }

    modifier HasTimePassed() {
        if ((block.timestamp - s_lastTimeStamp) <= i_interval) {
            revert Raffle__NotEnoughTimeHasPassed();
        }
        _;
    }

    ////////////////////////////////////
    /////                          /////
    /////        Constructor       /////
    /////                          /////
    ////////////////////////////////////
    constructor(
        uint256 entranceFee,
        uint256 interval,
        address vrfCoordinator,
        bytes32 gasLane,
        uint256 subscriptionId,
        uint32 callbackGasLimit
    ) VRFConsumerBaseV2Plus(vrfCoordinator) {
        i_entranceFee = entranceFee;
        i_interval = interval;
        i_owner = msg.sender;
        i_keyHash = gasLane;
        i_subscriptionId = subscriptionId;
        i_callbackGasLimit = callbackGasLimit;

        s_lastTimeStamp = block.timestamp;
        s_raffleState = RaffleState.OPEN; // Or we can write like this s_raffleState = RaffleState(0)
    }

    ///////////////////////////////////////////
    /////                                 /////
    /////      Payable/external Funcs     /////
    /////                                 /////
    ///////////////////////////////////////////
    function enterRaffle() external payable RaffleOpen {
        if (msg.value != i_entranceFee) {
            revert Raffle__NotSentExactETHToEnterRaffle();
        } // 157 Gas

        // require(msg.value == i_entranceFee, "Did not sen enough eth to enter the raffle."); // 424 Gas - use if instead for gas optimization

        if (s_players.length == 0) {
            s_lastTimeStamp = block.timestamp;
        }
        emit RaffleEntered(msg.sender);
        s_players.push(payable(msg.sender));
    }

    /**
     * @dev This is the function that the Chainlink Keeper nodes call
     * they look for `upkeepNeeded` to return True.
     * the following should be true for this to return true:
     * 1. The time interval has passed between raffle runs.
     * 2. The lottery is open.
     * 3. The contract has ETH.
     * 4. Implicitly, your subscription is funded with LINK.
     * @param -ignored
     * @return upkeepNeeded - true if it's time to restart the lottery
     * @return performData
     */
    function checkUpkeep(
        bytes calldata /* checkData */
    )
    external
    view
    override
//    hasPlayersEntered
//    RaffleOpen
//    HasTimePassed
    returns (bool upkeepNeeded, bytes memory performData)
    {
        bool isOpen = RaffleState.OPEN == s_raffleState;
        bool timePassed = ((block.timestamp - s_lastTimeStamp) > i_interval); // this line is for testing the contract only and we are checking that in modifiers so no needed to do that here again.
        bool hasPlayers = s_players.length > 0;
        bool hasBalance = address(this).balance > 0;
//        upkeepNeeded = hasBalance;
        upkeepNeeded = (timePassed && isOpen && hasBalance && hasPlayers); // this line is for testing the contract only and we are checking that in modifiers so no needed to do that here again.
        performData = "";
    }

    function performUpkeep(bytes calldata /* performData */) external override
//    hasPlayersEntered
//    RaffleOpen
//    HasTimePassed
    {
        (bool checkUpKeepNeeded,) = this.checkUpkeep(""); // Or you can make checkUpkeep public and the param checkData - memory, because a calldata is naver can be made inside the contract, it always can made from user inputs.
        if (!checkUpKeepNeeded) {
            revert Raffle__UpkeepNeededFalse(address(this).balance, s_players.length, s_raffleState);
        }
        s_raffleState = RaffleState.CALCULATING;

        VRFV2PlusClient.RandomWordsRequest memory request = VRFV2PlusClient
            .RandomWordsRequest({
            keyHash: i_keyHash,
            subId: i_subscriptionId,
            requestConfirmations: REQUEST_CONFIRMATIONS,
            callbackGasLimit: i_callbackGasLimit,
            numWords: NUM_WORDS,
            extraArgs: VRFV2PlusClient._argsToBytes(
                VRFV2PlusClient.ExtraArgsV1({nativePayment: false})
            )
        });

        uint256 requestId = s_vrfCoordinator.requestRandomWords(request);
        emit RequestedRaffleWinner(requestId);
    }

    ///////////////////////////////////////////
    /////                                 /////
    /////          Internal Funcs         /////
    /////                                 /////
    ///////////////////////////////////////////
    // CEI - Checks, Effects, Interactions pattern
    function fulfillRandomWords(
        uint256 /* requestId */,
        uint256[] calldata randomWords
    ) internal override hasPlayersEntered {
        // Checks - here checks are done by the modifier/modifiers

        // Effects - (Internal contract states)
        uint256 indexOfWinner = randomWords[0] % s_players.length;
        address payable recentWinner = s_players[indexOfWinner];
        s_recentWinner = recentWinner;

        s_raffleState = RaffleState.OPEN;
        s_players = new address payable[](0);
        s_lastTimeStamp = block.timestamp;
        emit WinnerPicked(s_recentWinner);

        // Interactions - (External Contract Interactions)
        (bool success,) = recentWinner.call{value: address(this).balance}("");
        if (!success) {
            revert Raffle__TransferFailed();
        }
    }

    ////////////////////////////////////
    /////                          /////
    /////      Getter Funcs        /////
    /////                          /////
    ////////////////////////////////////
    function getEntranceFee() external view returns (uint256) {
        return i_entranceFee;
    }

    function getOwner() external view returns (address) {
        return i_owner;
    }

    function getRaffleState() external view returns (RaffleState){
        return s_raffleState;
    }

    function getPlayer(uint256 indexOfPlayer) external view returns (address){
        return s_players[indexOfPlayer];
    }

    function getLastTimeStamp() external view returns (uint256){
        return s_lastTimeStamp;
    }

    function getRecentWinner() external view returns (address) {
        return s_recentWinner;
    }

    function getInterval() external view returns (uint256) {
        return i_interval;
    }

    function getPlayersLength() external view returns (uint256) {
        return s_players.length;
    }
}
