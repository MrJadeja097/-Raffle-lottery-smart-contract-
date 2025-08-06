//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "../../lib/forge-std/src/Test.sol";
import {console} from "../../lib/forge-std/src/console.sol";
import {Raffle} from "../../src/Raffle.sol";
import {DeployRaffle} from "../../script/DeployRaffle.s.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {Vm} from "../../lib/forge-std/src/Vm.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";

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

    ///////////////////////////////
    /////                     /////
    /////      Modifiers      /////
    /////                     /////
    ///////////////////////////////
    modifier EnteredRaffle() {
        vm.prank(PLAYER);
        raffle.enterRaffle{value: enteranceFee}();
        vm.warp(block.timestamp + interval + 1); // will make the local blockchain time to newTimeStamp which we can set.
        vm.roll(block.number + 1); // vm.roll is used for block progression, it sets block.number.
        _;
    }

    modifier skipFork() {
        if(block.chainid != 31337){
            return;
        }
        _;
    }

    function testRaffleInitializesInOpenState() public view {
        assert(raffle.getRaffleState() == Raffle.RaffleState.OPEN);
    }

    ///////////////////////////////////////
    /////                             /////
    /////      Test Enter Raffle      /////
    /////                             /////
    ///////////////////////////////////////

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
        vm.prank(PLAYER);
        vm.expectRevert(Raffle.Raffle__RaffleNotOpen.selector);
        raffle.enterRaffle{value: enteranceFee}();
    }

    function testEnteringRaffleChangesTimestamp() public {
        // Arrange
        vm.prank(PLAYER);
        // Act
        raffle.enterRaffle{value: enteranceFee}();
        // Assert
        assert(block.timestamp == raffle.getLastTimeStamp());
    }

    function testEnteringRaffleDoesNotChangeTimestampIfSomeoneAlreadyEntered() public {
        // Arrange
        vm.prank(PLAYER);
        raffle.enterRaffle{value: enteranceFee}();
        vm.warp(raffle.getLastTimeStamp() + 15);
        vm.roll(2);
        address player2 = makeAddr("Jadeja");
        vm.deal(player2, STARTING_AMOUNT);
        vm.prank(player2);
        // Act
        raffle.enterRaffle{value: enteranceFee}();
        // Assert
        assert(block.timestamp != raffle.getLastTimeStamp());
        assert(raffle.getPlayersLength() == 2);
    }

    ////////////////////////////////////////
    /////                              /////
    /////      Test Check Up Keep      /////
    /////                              /////
    ////////////////////////////////////////

//    function testCheckUpKeepReturnsFalseIfItHasNoBalance() public {  // testCheckUpKeepReturnsFalseIfItHasNoBalance // we can not run this because the first modifier checking if someOne is entered or not and if someOne is entered there is a balance of contract so we cannot run this.
//        // Arrange
//        vm.warp(block.timestamp + interval + 1);
//        vm.roll(block.number + 1);
//        // Act
//        (bool upkeepNeeded, ) = raffle.checkUpkeep("");
//        // Assert
//        assert(!upkeepNeeded);
//        // For this test to run successfully i have commented the first 2 modifier of checkUpKeep function which is not practical for all test to run at same time.
//    }

    function testCheckUpKeepNotRunAndRevertErrorIfEnoughTimeNotPassed() public { // here also we need to make other modifier comment out.
        // Arrange
        vm.prank(PLAYER);
        raffle.enterRaffle{value: enteranceFee}();
        // Act / Assert
        vm.expectRevert(Raffle.Raffle__NotEnoughTimeHasPassed.selector);
        (bool upkeepNeeded, ) = raffle.checkUpkeep("");
    }

    function testCheckUpKeepNotRunAndRevertErrorIfNoOneIsEnteredRaffle() public {
        // Arrange

        // Act / Assert
        vm.expectRevert(Raffle.Raffle__NoOneHadEnteredRaffle.selector);
        (bool upkeepNeeded, ) = raffle.checkUpkeep("");
    }

    function testCheckUpKeepNotRunAndRevertErrorIfRaffleIsNotOpen() public EnteredRaffle {
        // Arrange
//        vm.prank(PLAYER);
//        raffle.enterRaffle{value: enteranceFee}();
//        vm.warp(block.timestamp + interval + 1); // will make the local blockchain time to newTimeStamp which we can set.
//        vm.roll(block.number + 1); // vm.roll is used for block progression, it sets block.number.
//        This 4 lines are very repetitive so covered in enterRaffle modifier
        raffle.performUpkeep("");
        // Act / Assert
        vm.expectRevert(Raffle.Raffle__RaffleNotOpen.selector);
        (bool upkeepNeeded, ) = raffle.checkUpkeep("");
    }

    function testCheckUpKeepReturnsTrueIfAllIsOk() public EnteredRaffle {
        // Arrange
        // Act
        (bool upkeepNeeded, ) = raffle.checkUpkeep("");
        // Assert
        assert(upkeepNeeded);
    }

    ////////////////////////////////////////// 
    /////                                /////
    /////      Test Perform Up Keep      /////
    /////                                /////
    //////////////////////////////////////////

    function testPerformUpKeepOnlyRunsIfCheckUpKeepIsTrue() public EnteredRaffle {
        // Arrange
        // Act / Assert
        raffle.performUpkeep("");
    }

//    function testPerformUpKeepRevertsErrorIfCheckUpKeepIsFalse() public { // for this i also needed to comment the modifiers of checkUpKeep function. And alo the modifiers of performUpKeep function.
//        // Arrange
//        uint256 currentBalance = 0;
//        uint256 playersEntered = 0;
//        Raffle.RaffleState rState = raffle.getRaffleState();
//
//        vm.prank(PLAYER);
//        raffle.enterRaffle{value: enteranceFee}();
//        currentBalance = currentBalance + enteranceFee;
//        playersEntered = 1;
//        // Act / Assert
//        vm.expectRevert(abi.encodeWithSelector(Raffle.Raffle__UpkeepNeededFalse.selector, currentBalance, playersEntered, rState));
//        raffle.performUpkeep("");
//    }

    function testPerformUpKeepUpdatesRaffleStateAndEmitsRequestId() public EnteredRaffle {
        // Arrange

        // Act
        vm.recordLogs();
        raffle.performUpkeep("");
        Vm.Log[] memory entries = vm.getRecordedLogs();
        bytes32 requestId = entries[1].topics[1]; // the 0 index entry will be the vrfCoordinator's event log and our 1 index event and ever event will have something always at 0 ondex, so you are passing any param in event it starts from 1 index.

        // Assert
        Raffle.RaffleState rState = raffle.getRaffleState();
        assert(uint256(requestId) > 0);
        assert(rState == Raffle.RaffleState.CALCULATING);
    }

    ///////////////////////////////////////////////
    /////                                     /////
    /////      Test FulFill Random Words      /////
    /////                                     /////
    ///////////////////////////////////////////////

    function testFullFilledRandomWordsCanBeOnlyCalledAfterPerformUpkeep(uint256 randomRequestId) public EnteredRaffle skipFork {
        // Arrange
        // Act / Assert
        vm.expectRevert(VRFCoordinatorV2_5Mock.InvalidRequest.selector);
        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(randomRequestId, address (raffle));
    }

    function testFulFillRandomWordsPicksWinnerResetsAndSendsMoney() public EnteredRaffle skipFork {
        // Arrange
        uint256 additionalEntrants = 4; // total - 5
        uint256 startingIndex = 1;
        address expectedWinner = address(1);

        for (uint256 i = startingIndex; i < startingIndex + additionalEntrants; i++) {
            address newPlayer = address (uint160(i));
            hoax(newPlayer, 1 ether);
            raffle.enterRaffle{value: enteranceFee}();
        }
        uint256 winnerStartingBalance = expectedWinner.balance;
        uint256 startingTimeStamp = raffle.getLastTimeStamp();

        // Act
        vm.recordLogs();
        raffle.performUpkeep("");
        Vm.Log[] memory entries = vm.getRecordedLogs();
        bytes32 requestId = entries[1].topics[1];
        VRFCoordinatorV2_5Mock(vrfCoordinator).fulfillRandomWords(uint256(requestId), address(raffle));

        // Assert
        address recentWinner = raffle.getRecentWinner();
        Raffle.RaffleState rState = raffle.getRaffleState();
        uint256 winnerBalance = recentWinner.balance;
        uint256 endingTimeStamp = raffle.getLastTimeStamp();
        uint256 prize = enteranceFee * (additionalEntrants + 1);

        assert(recentWinner == expectedWinner);
        assert(uint256(rState) == uint256(Raffle.RaffleState.OPEN));
        assert(winnerBalance == winnerStartingBalance + prize);
        assert(endingTimeStamp > startingTimeStamp);
    }

}