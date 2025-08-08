// SPDX-License-Identifier: MIT

// Here (n.d.r. in this script?) we will:
// 1. Deploy mocks when we're on a local Anvil chain
// 2. Keep track of contract addresses across different chains - e.g.
//   - Sepolia ETH/USD Price Feed Address
//   - Mainnet ETH/USD Price Feed Address
//   - etc...

pragma solidity ^0.8.19;

import {Script} from "./../lib/forge-std/src/Script.sol";
import {DeployFundMe} from "../script/DeployFundMe.s.sol";
import {MockV3Aggregator} from "../test/mocks/MockV3Aggregator.sol";

contract HelperConfig is Script {
    // This script deploys the HelperConfig contract
    // and returns the price feed address for the current network

    NetworkConfig public activeNetworkConfig;

    uint256 public constant SEPOLIA_CHAIN_ID = 11155111;
    uint256 public constant ANVIL_LOCAL_CHAIN_ID = 31337;
    uint8 public constant DECIMALS = 8;
    int256 public constant INITIAL_PRICE = 2000e8; // 2000 USD in 8 decimals

    struct NetworkConfig {
        address priceFeed; // ETH/USD Price Feed Address
    }

    constructor() {
        if (block.chainid == SEPOLIA_CHAIN_ID) {
            // Sepolia
            activeNetworkConfig = getSepoliaEthConfig();
        } else if (block.chainid == ANVIL_LOCAL_CHAIN_ID) {
            // Anvil
            activeNetworkConfig = getOrCreateAnvilEthConfig();
        } else {
            // Mainnet or other networks
            revert("Unsupported network");
        }
    }

    function getSepoliaEthConfig() public pure returns (NetworkConfig memory) {
        // Sepolia ETH Config
        NetworkConfig memory sepoliaConfig = NetworkConfig({
            priceFeed: 0x694AA1769357215DE4FAC081bf1f309aDC325306 // Sepolia ETH/USD Price Feed Address
        });
        return sepoliaConfig;
    }

    function getOrCreateAnvilEthConfig() public returns (NetworkConfig memory) {
        // Anvil Config
        // 1. Deploy a mock price feed contract (fake/dummy contract)
        // 2. Return the mock price feed address

        if (activeNetworkConfig.priceFeed != address(0)) {
            // If the price feed is already set/deployed, return it
            return activeNetworkConfig;
        }

        vm.startBroadcast();
        MockV3Aggregator mockPriceFeed = new MockV3Aggregator(
            DECIMALS,
            INITIAL_PRICE
        ); // 2000 USD in 8 decimals
        vm.stopBroadcast();

        NetworkConfig memory anvilConfig = NetworkConfig({
            priceFeed: address(mockPriceFeed) // Address of the mock price feed
        });

        return anvilConfig;
    }
}
