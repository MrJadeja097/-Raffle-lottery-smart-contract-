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
pragma solidity 0.8.18;

import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";
import {AutomationCompatibleInterface} from "@chainlink/contracts/src/v0.8/automation/interfaces/AutomationCompatibleInterface.sol";

////////////////////////////////////
/////                          /////
/////      Custom Errors       /////
/////                          /////
////////////////////////////////////
error Raffle_NotSendedExcectETHtToEnterRaffle();
error Raffle_NoOneHadEnteredRaffle();
error Raffle_NotEnoughTimeHasPassed();
error Raffle_TransferFailed();
error Raffle_RaffleNotOpen();
error Raffle_UpkeepNeededFalse();

/**
 * @title A sample Raffle contract
 * @author Yashrajsinh Jadeja
 * @notice This is for creating sample Raffle
 * @dev Implemented Chinlink VRFv2
 */
contract Raffle is VRFConsumerBaseV2Plus, AutomationCompatibleInterface {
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
    uint256 private immutable i_entryFee;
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

    ////////////////////////////////////
    /////                          /////
    /////         modifiers        /////
    /////                          /////
    ////////////////////////////////////
    modifier hasPlayersEntered() {
        if (s_players.length == 0) {
            revert Raffle_NoOneHadEnteredRaffle();
        }
        _;
    }

    modifier RaffleOpen() {
        if (s_raffleState != RaffleState.OPEN) {
            revert Raffle_RaffleNotOpen();
        }
        _;
    }

    modifier HasTimePassed() {
        if ((block.timestamp - s_lastTimeStamp) <= i_interval) {
            revert Raffle_NotEnoughTimeHasPassed();
        }
        _;
    }

    ////////////////////////////////////
    /////                          /////
    /////        Constructor       /////
    /////                          /////
    ////////////////////////////////////
    constructor(
        uint256 entryFee,
        uint256 interval,
        address vrfCoordinator,
        bytes32 gasLane,
        uint256 subscriptionId,
        uint32 callbackGasLimit
    ) VRFConsumerBaseV2Plus(vrfCoordinator) {
        i_entryFee = entryFee;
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
    function entryRaffle() external payable RaffleOpen {
        if (msg.value != i_entryFee) {
            revert Raffle_NotSendedExcectETHtToEnterRaffle();
        } // 157 Gas

        // require(msg.value == i_entryFee, "Did not sen enough eth to enter the raffle."); // 424 Gas - use if insted for gas optimization

        s_players.push(payable(msg.sender));

        emit RaffleEntered(msg.sender);
    }

    /**
     * @dev This is the function that the Chainlink Keeper nodes call
     * they look for `upkeepNeeded` to return True.
     * the following should be true for this to return true:
     * 1. The time interval has passed between raffle runs.
     * 2. The lottery is open.
     * 3. The contract has ETH.
     * 4. Implicity, your subscription is funded with LINK.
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
        hasPlayersEntered
        RaffleOpen
        HasTimePassed
        returns (bool upkeepNeeded, bytes memory performData )
    {
        bool hadBallance = address(this).balance > 0;
        upkeepNeeded = hadBallance;
        performData = "";
    }

    function performUpkeep(bytes calldata /* performData */) external override hasPlayersEntered RaffleOpen HasTimePassed {

        (bool checkUpKeepNeeded, ) = this.checkUpkeep(""); // Or you can make checkUpkeep public and the param checkData - memory, because a calldata is naver can be made inside the contract, it always can made from user inputs.
        if (!checkUpKeepNeeded) {
            revert Raffle_UpkeepNeededFalse();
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
    }

    ///////////////////////////////////////////
    /////                                 /////
    /////          Internal Funcs         /////
    /////                                 /////
    ///////////////////////////////////////////
    // CEI - Checks, Effects, Intractions pattern
    function fulfillRandomWords(
        uint256 requestId,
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
        (bool success, ) = recentWinner.call{value: address(this).balance}("");
        if (!success) {
            revert Raffle_TransferFailed();
        }
    }

    ////////////////////////////////////
    /////                          /////
    /////      Getter Funcs        /////
    /////                          /////
    ////////////////////////////////////
    function getEntryFee() external view returns (uint256) {
        return i_entryFee;
    }

    function getOwner() external view returns (address) {
        return i_owner;
    }
}
