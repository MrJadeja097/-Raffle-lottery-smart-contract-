// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

error HelperConfig_InvalidChianId();

import {Script} from "forge-std/Script.sol";
import {VRFCoordinatorV2_5Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2_5Mock.sol";
import {LinkToken} from "../test/mocks/LinkToken.sol";

abstract contract CodeConstants {
    // vrf mock values
    uint96 public VRF_MOCK_BASE_FEE = 25e16;
    uint96 public VRF_MOCK_GAS_PRICE = 1e9;
    // LINK / ETH price
    int256 public VRF_MOCK_WEI_PER_UINT_LINK = 4e15;

    uint32 public constant SEPOLIA_ETH_CHAIN_ID = 11155111;
    uint32 public constant AMOY_POL_CHAIN_ID = 80002;
    uint32 public constant LOCAL_CHAIN_ID = 31337;
}

contract HelperConfig is Script, CodeConstants {
    struct NetworkConfig {
        uint256 enteranceFee;
        uint256 interval;
        address vrfCoordinator;
        bytes32 gasLane;
        uint256 subscriptionId;
        uint32 callbackGasLimit;
        address link; // as the new VRF there is only fund with native currency function is available, so no link use
        address account;
    }

    NetworkConfig public localNetworkConfig;
    mapping(uint256 chainId => NetworkConfig) public networkConfigs;

    constructor() {
        networkConfigs[SEPOLIA_ETH_CHAIN_ID] = getSepoliaEthConfig();
        networkConfigs[AMOY_POL_CHAIN_ID] = getAmoyPolConfig();
    }

    function getConfigByChainId(uint256 chainId) private returns (NetworkConfig memory) {
        if (networkConfigs[chainId].vrfCoordinator != address(0)) {
            return networkConfigs[chainId];
        } else if (chainId == LOCAL_CHAIN_ID) {
            localNetworkConfig = getOrCreateAnvilConfig();
            return localNetworkConfig;
        } else {
            revert HelperConfig_InvalidChianId();
        }
    }

    function getConfig() public returns (NetworkConfig memory) {
        return getConfigByChainId(block.chainid);
    }


    function getSepoliaEthConfig() public pure returns (NetworkConfig memory) {
        return
            NetworkConfig({
                enteranceFee: 1e16,
                interval: 240,
                vrfCoordinator: 0x9DdfaCa8183c41ad55329BdeeD9F6A8d53168B1B,
                gasLane: 0x787d74caea10b2b357790d5b5247c2f63d1d91572a9846f780606e4d953677ae,
                callbackGasLimit: 500000,
                subscriptionId: 0,
                link: 0x779877A7B0D9E8603169DdbD7836e478b4624789,
                account: 0x3A69dBA05e259F81b74B19404fc43B9C98E13890
        });
    }

    function getAmoyPolConfig() public pure returns (NetworkConfig memory) {
        return
            NetworkConfig({
                enteranceFee: 1e16 ,
                interval: 240,
                vrfCoordinator: 0x343300b5d84D444B2ADc9116FEF1bED02BE49Cf2,
                gasLane: 0x816bedba8a50b294e5cbd47842baf240c2385f2eaf719edbd4f250a137a8c899,
                callbackGasLimit: 500000,
                subscriptionId: 47923819769945750995713807866549188995865815894572256676563073743238573208299,
                link: 0x0Fd9e8d3aF1aaee056EB9e802c3A762a667b1904,
                account: 0x3A69dBA05e259F81b74B19404fc43B9C98E13890
        });
    }

    function getOrCreateAnvilConfig() public returns (NetworkConfig memory) {
        //check to see if we set an active network config
        if (localNetworkConfig.vrfCoordinator != address(0)) {
            return localNetworkConfig;
        }

        //Deploy mocks and such
        vm.startBroadcast();
        VRFCoordinatorV2_5Mock vrfCoordinatorMock = new VRFCoordinatorV2_5Mock(
            VRF_MOCK_BASE_FEE,
            VRF_MOCK_GAS_PRICE,
            VRF_MOCK_WEI_PER_UINT_LINK
        );
        LinkToken linkToken = new LinkToken();
        vm.stopBroadcast();

        return
            NetworkConfig({
            enteranceFee: 1e16,
            interval: 240,
            vrfCoordinator: address(vrfCoordinatorMock),
            gasLane: 0x816bedba8a50b294e5cbd47842baf240c2385f2eaf719edbd4f250a137a8c899, // doesn't matter
            callbackGasLimit: 500000, // doesn't matter
            subscriptionId: 0,
            link: address(linkToken),
            account:0x1804c8AB1F12E6bbf3894d4083f33e07309d1f38
        });
    }
}
