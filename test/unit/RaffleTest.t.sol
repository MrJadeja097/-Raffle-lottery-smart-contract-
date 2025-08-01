//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "../../lib/forge-std/src/Test.sol";
import {console} from "../../lib/forge-std/src/console.sol";
import {Raffle} from "../../src/Raffle.sol";
import {DeployRaffle} from "../../script/DeployRaffle.s.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";

contract RaffleTest is Test {
    Raffle public raffle;
    HelperConfig public helperConfig;

    uint256 public enteranceFee;
    uint256 public interval;
    address public vrfCoordinator;
    bytes32 public gasLane;
    uint256 public subscriptionId;
    uint32 public callbackGasLimit;

    address public PLAYER = makeAddr("Yashrajsinh");
    uint256 public STARTING_AMOUNT = 10 ether;

    event RaffleEntered(address indexed player);
    event WinnerPicked(address indexed winner);

    function setUp() external {
        DeployRaffle deployer = new DeployRaffle();
        (raffle, helperConfig) = deployer.deployContract();
        HelperConfig.NetworkConfig  memory config = helperConfig.getConfig();
        enteranceFee = config.enteranceFee;
         interval= config.interval;
         vrfCoordinator= config.vrfCoordinator;
         gasLane= config.gasLane;
         subscriptionId= config.subscriptionId;
         callbackGasLimit= config.callbackGasLimit;

        vm.deal(PLAYER, STARTING_AMOUNT);
    }

    function testRaffleInitializesInOpenState() public view {
        assert(raffle.getRaffleState() == Raffle.RaffleState.OPEN);
    }

    function testRaffleRevertWhenYouDoNotPayEnough() public {
        // Arrange
        vm.prank(PLAYER);
        // Act / Assert
        vm.expectRevert(Raffle.Raffle__NotSentExactETHToEnterRaffle.selector);
        raffle.enterRaffle();
    }

    function testRaffleRecordsPlayersWhenTheyEnter() public {
        // Arrange
        vm.prank(PLAYER);
        // Act
        raffle.enterRaffle{value: enteranceFee}();
        // Assert
        address playerRecorded = raffle.getPlayer(0);
        assert( playerRecorded == PLAYER );
    }

    function testEnteringRaffleEmitsEvent() public {
        /// Arrange
        vm.prank(PLAYER);
        // Act
        vm.expectEmit(true, false, false, false, address(raffle));
        emit RaffleEntered(address (PLAYER));
        // Assert
        raffle.enterRaffle{value:enteranceFee}();
    }

    function testPlayerCouldNotEnterWhenRaffleStateIsCalculating() public {
        // Arrange
        vm.prank(PLAYER);
        raffle.enterRaffle{value: enteranceFee}();
        vm.warp(block.timestamp + interval + 1); // will make the local blockchain time to newTimeStamp which we can set.
        vm.roll(block.number + 1); // vm.roll is used for block progression, it sets block.number
        raffle.performUpkeep("");

        // Act / Assert
        vm.expectRevert(Raffle.Raffle__RaffleNotOpen.selector);
        vm.prank(PLAYER);
        raffle.enterRaffle{value: enteranceFee}();
    }

    function testCheckUpKeepReturnsfalseIfItHasNoBalance() public {  // testCheckUpKeepReturnsFalseIfItHasNoBalance // we can not run this because the first modifier checking if someOne is entered or not and if someOne is entered there is a balance of contract so we cannot run this.
        // Arrange
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);
        // Act
        (bool upkeepNeeded, ) = raffle.checkUpkeep("");
        // Assert
        assert(!upkeepNeeded);
        // For this test to run successfully i have commented the first 2 modifier of checkUpKeep function which is not practical for all test to run at same time.
    }

    function testCheckUpKeepNotRunAndRevertErrorIfEnoughTimeNotPassed() public { // here also we need to make other modifier comment out.
        // Arrange
        vm.prank(PLAYER);
        raffle.enterRaffle{value: enteranceFee}();
        // Act / Assert
        vm.expectRevert(Raffle.Raffle__NotEnoughTimeHasPassed.selector);
        (bool upkeepNeeded, ) = raffle.checkUpkeep("");
    }
}