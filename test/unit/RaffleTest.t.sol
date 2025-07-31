//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "../../lib/forge-std/src/Test.sol";
import {Raffle} from "../../src/Raffle.sol";
import {DeployRaffle} from "../../script/DeployRaffle.s.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";

contract RaffleTest is Test {
    Raffle public raffle;
    HelperConfig public helperConfig;

    uint256 public entranceFee;
    uint256 public interval;
    address public vrfCoordinator;
    bytes32 public gasLane;
    uint256 public subscriptionId;
    uint32 public callbackGasLimit;

    address public PLAYER = makeAddr("Yashrajsinh");
    uint256 public STARTING_AMOUNT = 10 ether;

    function setUp() external {
        DeployRaffle deployer = new DeployRaffle();
        (raffle, helperConfig) = deployer.deployContract();
        HelperConfig.NetworkConfig  memory config = helperConfig.getConfig();
        entranceFee = config.entranceFee;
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
        vm.expectRevert(Raffle.Raffle__NotSendedExcectETHToEnterRaffle.selector);
        raffle.entryRaffle();
    }

    function testRaffleRecordsPlayersWhenTheyEnter() public {
        // Arrange
        vm.prank(PLAYER);
        // Act
        raffle.entryRaffle{value: entranceFee}();
        // Asssert
        address playerRecorded = raffle.getPlayer(0);
        assert( playerRecorded == PLAYER );
    }
}
