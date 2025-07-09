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
pragma solidity ^0.8.18;

/**
 * @title A sample Raffle contract
 * @author Yashrajsinh Jadeja
 * @notice This is for creating sample Raffle
 * @dev Implemented Chinlink VRFv2
 */
contract Raffle {
    ////////////////////////////////////
    /////                          /////
    /////      Custom Errors       /////
    /////                          /////
    ////////////////////////////////////
    error Raffle_NotSendedExcectETHtToEnterRaffle();
    error Raffle_NoOneHadEnteredRaffle();
    error Raffle_NotEnoughTimeHasPassed();

    ////////////////////////////////////
    /////                          /////
    /////      State Variables     /////
    /////                          /////
    ////////////////////////////////////
    uint256 private immutable i_entryFee;
    address private immutable i_owner;
    uint256 private immutable i_interval;
    address payable[] private s_players;
    uint256 private s_lastTimeStamp;

    ////////////////////////////////////
    /////                          /////
    /////          Events          /////
    /////                          /////
    ////////////////////////////////////
    event RaffleEntered(address indexed  _player);


    ////////////////////////////////////
    /////                          /////
    /////        Constructor       /////
    /////                          /////
    ////////////////////////////////////
    constructor(uint256 _entryFee, uint256 _interval) {
        i_entryFee = _entryFee;
        i_interval = _interval;
        s_lastTimeStamp = block.timestamp;
        i_owner = msg.sender;
    }

    ///////////////////////////////////////////
    /////                                 /////
    /////      Payable/external Funcs     /////
    /////                                 /////
    ///////////////////////////////////////////

    function entryRaffle() external payable {
        if (msg.value != i_entryFee) {
            revert Raffle_NotSendedExcectETHtToEnterRaffle();
        } // 157 Gas

        // require(msg.value == i_entryFee, "Did not sen enough eth to enter the raffle."); // 424 Gas - use if insted for gas optimization

        s_players.push(payable(msg.sender));
        emit RaffleEntered(msg.sender);
    }

    function pickWinner() external {
        if (s_players.length == 0) {
            revert Raffle_NoOneHadEnteredRaffle();
        }

        if ((block.timestamp - s_lastTimeStamp) <= i_interval) {
            revert Raffle_NotEnoughTimeHasPassed();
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
