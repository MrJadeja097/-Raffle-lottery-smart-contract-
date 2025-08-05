// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script} from "../lib/forge-std/src/Script.sol";
import {console} from "lib/forge-std/src/console.sol";
import {HelperConfig, CodeConstants} from "./HelperConfig.s.sol";
import {VRFCoordinatorV2_5Mock} from "../lib/chainlink-brownie-contracts/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {VRFCoordinatorV2_5} from "../lib/chainlink-brownie-contracts/contracts/src/v0.8/vrf/dev/VRFCoordinatorV2_5.sol";
import {DevOpsTools} from "../lib/foundry-devops/src/DevOpsTools.sol";
import {LinkToken} from "../test/mocks/LinkToken.sol";

contract CreateSubscription is Script{
    function createSubscriptionUsingConfig() public returns(uint256, address) {
        console.log("Creating subscription in config");
        HelperConfig helperConfig = new HelperConfig();
        address  vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
        address account = helperConfig.getConfig().account;

        // TODO: create subscription ...
        uint256 subId = createSubscription(vrfCoordinator, account);
        return (subId, vrfCoordinator);
    }

    function createSubscription(address vrfCoordinator, address account) public returns(uint256) {
        console.log("Creating subscription  for : ", account);
        vm.startBroadcast(account);
        uint256 subId = VRFCoordinatorV2_5Mock(vrfCoordinator).createSubscription();
//        uint256 subId = VRFCoordinatorV2_5(vrfCoordinator).createSubscription();
        vm.stopBroadcast();
        return subId;
    }

    function run() public {
        createSubscriptionUsingConfig();
    }
}

contract FundSubscription is Script, CodeConstants{
    uint256 public constant FUND_AMOUNT = 4 ether; // 1 Link

    function fundSubscriptionUsingConfig() public {
        HelperConfig helperConfig = new HelperConfig();
        address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
        uint256 subId = helperConfig.getConfig().subscriptionId;
        address linkToken = helperConfig.getConfig().link;
        address account = helperConfig.getConfig().account;

        // TODO: Fund it !!
        fundSubscription(vrfCoordinator, subId , linkToken, account );
    }

    function fundSubscription(address vrfCoordinator, uint256 subId, address linkToken, address account ) public {
        console.log("Funding subscription : ", subId);
        console.log("Using VEFCoordinator : ", vrfCoordinator);
        console.log("On chainId : ", block.chainid);

        if (block.chainid == LOCAL_CHAIN_ID){
            vm.startBroadcast();
            VRFCoordinatorV2_5Mock(vrfCoordinator).fundSubscription(subId, FUND_AMOUNT * 100);
//            VRFCoordinatorV2_5(vrfCoordinator).fundSubscriptionWithNative{value: FUND_AMOUNT * 100}(subId);
            vm.stopBroadcast();
        }else {
            console.log(msg.sender);
            console.log(LinkToken(linkToken).balanceOf(msg.sender));
            console.log(address(this));
            console.log(LinkToken(linkToken).balanceOf(address(this)));
//            console.log("Balance of Jadeja: ", LinkToken(linkToken).balanceOf(account));
            vm.startBroadcast(account);
            LinkToken(linkToken).transferAndCall(vrfCoordinator, FUND_AMOUNT, abi.encode(subId));
            vm.stopBroadcast();
        }
    }

    function run() public {
        fundSubscriptionUsingConfig();
    }
}


contract AddConsumer is Script{
    function addConsumerUsingConfig(address mostRecentlyDeployed) public {
        HelperConfig helperConfig = new HelperConfig();
        uint256 subId = helperConfig.getConfig().subscriptionId;
        address  vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
        address account = helperConfig.getConfig().account;

        // TODO : Add consumer ...
        addConsumer(mostRecentlyDeployed, vrfCoordinator, subId, account);
    }

    function addConsumer(address contractToAddVrf, address vrfCoordinator, uint256 subId, address account) public {
        console.log("Adding Subscription of Raffle : ",contractToAddVrf);
        vm.startBroadcast(account);
        VRFCoordinatorV2_5Mock(vrfCoordinator).addConsumer(subId, contractToAddVrf);
//        VRFCoordinatorV2_5(vrfCoordinator).addConsumer(subId, contractToAddVrf);
        vm.stopBroadcast();
    }

    function run() public {
        address mostRecentlyDeployed = DevOpsTools.get_most_recent_deployment("Raffle", block.chainid);
        addConsumerUsingConfig(mostRecentlyDeployed);
    }
}