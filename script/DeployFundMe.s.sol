// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {FundMe} from "./../src/FundMe.sol";
import {Script} from "./../lib/forge-std/src/Script.sol";
import {HelperConfig} from "./HelperConfig.s.sol";

contract DeployFundMe is Script {
    // if we are on a local Anvil chain, we will deploy mocks
    // otherwise, we will use the price feed address from the HelperConfig contract

    // This script dep loys the FundMe contract
    function run() external returns (FundMe) {
        HelperConfig helperConfig = new HelperConfig(); // we do this BEFORE the broadcast cause we don't wanna spend the gas for this on a real chain
        address ethUsdPriceFeedAddress = helperConfig.activeNetworkConfig(); // we're destructuring the activeNetworkConfig to get the price feed address

        // transactions starts here!
        vm.startBroadcast();
        // Mock price feed on local Anvil chain
        FundMe fundMe = new FundMe(
            ethUsdPriceFeedAddress // Price Feed Address
        );
        vm.stopBroadcast();
        return fundMe;
    }
}
