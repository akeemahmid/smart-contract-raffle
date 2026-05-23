// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import {Script} from "forge-std/Script.sol";
import {Raffle} from "../src/Raffle.sol";
import {HelperConfig} from "./HelperConfig.s.sol";
import {CreateSubscription, FundSubscription, Addconsumer} from "./Interactions.s.sol";

contract DeployRaffle is Script {
    // Raffle raffle;

    //   function run() external {

    // }
    function deployContract() public returns (Raffle, HelperConfig) {
        HelperConfig helperConfig = new HelperConfig();
        HelperConfig.NetworkConfig memory networkConfig = helperConfig
            .getConfig();
        if (networkConfig.subscriptionId == 0) {
            CreateSubscription createSubscription = new CreateSubscription();
            (
                networkConfig.subscriptionId,
                networkConfig.vrfCoordinator
            ) = createSubscription.createSubscription(
                networkConfig.vrfCoordinator,
                networkConfig.account
            );
            FundSubscription fundSubscription = new FundSubscription();
            fundSubscription.fundSubscription(
                networkConfig.vrfCoordinator,
                networkConfig.subscriptionId,
                networkConfig.linkToken,
                networkConfig.account
            );
            // networkConfig.subscriptionId = subId;
            // networkConfig.vrfCoordinator = vrfCoordinator;
        }
        vm.startBroadcast(networkConfig.account);
        Raffle raffle = new Raffle(
            networkConfig.entranceFee,
            networkConfig.interval,
            networkConfig.vrfCoordinator,
            networkConfig.gasLane,
            networkConfig.subscriptionId,
            networkConfig.callbackGasLimit
        );
        vm.stopBroadcast();
        Addconsumer addConsumer = new Addconsumer();
        // addConsumer.addConsumer(
        //     networkConfig.vrfCoordinator,
        //     networkConfig.subscriptionId,
        //     networkConfig.account,
        //     address(raffle)
        // );
        addConsumer.addConsumer(
            networkConfig.vrfCoordinator,
            networkConfig.subscriptionId,
            address(raffle),
            networkConfig.account
        );
        return (raffle, helperConfig);
    }
}
