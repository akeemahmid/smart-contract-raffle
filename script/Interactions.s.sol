// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import {Script, console} from "forge-std/Script.sol";
import {Raffle} from "../src/Raffle.sol";
import {HelperConfig, CodeConstants} from "./HelperConfig.s.sol";
import {VRFCoordinatorV2Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2Mock.sol";
import {LinkToken} from "../test/mocks/Linktoken.sol";
import {DevOpsTools} from "lib/foundry-devops/src/DevOpsTools.sol";

// import {}
contract CreateSubscription is Script {
    function createSubscriptionUsingConfig() public returns (uint64, address) {
        HelperConfig helperConfig = new HelperConfig();
        address account = helperConfig.getConfig().account;
        address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
        (uint64 subId, ) = createSubscription(vrfCoordinator, account);
        return (subId, vrfCoordinator);
    }

    function createSubscription(
        address vrfCoordinator,
        address account
    ) public returns (uint64, address) {
        console.log("Creating subscription on coordinator:", vrfCoordinator);
        vm.startBroadcast(account);
        // Here you would call the function to create a subscription on the VRF coordinator
        // For example, if the coordinator has a function like createSubscription(), you would call it here and handle the response to get the subscription ID.
        uint64 subId = uint64(
            VRFCoordinatorV2Mock(vrfCoordinator).createSubscription()
        );
        vm.stopBroadcast();

        console.log("Subscription created with ID:", subId);
        console.log(
            "Please update your HelperConfig with the new subscription ID."
        );
        return (subId, vrfCoordinator);
    }

    function run() external {
        createSubscriptionUsingConfig();
    }
}

contract FundSubscription is Script, CodeConstants {
    uint96 public constant FUND_AMOUNT = 1 ether;

    function fundSubscriptionUsingConfig() public {
        HelperConfig helperConfig = new HelperConfig();
        address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
        uint64 subId = helperConfig.getConfig().subscriptionId;
        address linkToken = helperConfig.getConfig().linkToken;
        // address account = helperConfig.getConfig().account;
        address account = helperConfig.getConfig().account;
        console.log("Funding subscription ID:", subId);
        console.log("Using VRF Coordinator:", vrfCoordinator);
        console.log("Using Link Token:", linkToken);
        fundSubscription(vrfCoordinator, subId, linkToken, account);
        // fundSubscription(vrfCoordinator, subId);
    }

    function fundSubscription(
        address vrfCoordinator,
        uint64 subId,
        address linkToken,
        address account
    ) public {
        console.log("Funding subscription on coordinator:", vrfCoordinator);
        if (block.chainid == LOCAL_CHAIN_ID) {
            vm.startBroadcast();
            VRFCoordinatorV2Mock(vrfCoordinator).fundSubscription(
                subId,
                FUND_AMOUNT * 100
            );
            vm.stopBroadcast();
        } else {
            vm.startBroadcast(account);
            LinkToken(linkToken).transferAndCall(
                vrfCoordinator,
                FUND_AMOUNT,
                abi.encode(subId)
            );
            vm.stopBroadcast();
        }

        // Here you would call the function to fund the subscription on the VRF coordinator
        // For example, if the coordinator has a function like fundSubscription(uint64 subId, uint256 amount), you would call it here with the appropriate subscription ID and funding amount.

        console.log("Subscription funded with amount:", FUND_AMOUNT);
    }

    function run() public {
        // address account = HelperConfig.getConfig().account;
        vm.startBroadcast();
        // Here you would call the function to fund the subscription on the VRF coordinator
        // For example, if the coordinator has a function like fundSubscription(uint64 subId, uint256 amount), you would call it here with the appropriate subscription ID and funding amount.
        vm.stopBroadcast();
    }
}

contract Addconsumer is Script {
    function addConsumerUsingConfig(address mostrecentlydeployed) public {
        HelperConfig helperConfig = new HelperConfig();
        address vrfCoordinator = helperConfig.getConfig().vrfCoordinator;
        uint64 subId = helperConfig.getConfig().subscriptionId;
        address account = helperConfig.getConfig().account;
        // address raffleContract = helperConfig.getConfig().vrfCoordinator;
        // console.log("Adding consumer to subscription ID:", subId);
        // console.log("Using VRF Coordinator:", vrfCoordinator);
        // console.log("Adding consumer contract:", raffleContract);
        // address account = helperConfig.getConfig().account;
        addConsumer(vrfCoordinator, subId, mostrecentlydeployed, account);
    }

    function addConsumer(
        address vrfCoordinator,
        uint64 subId,
        address consumerContract,
        address account
    ) public {
        console.log(
            "Adding consumer to subscription on coordinator:",
            vrfCoordinator
        );
        vm.startBroadcast(account);
        VRFCoordinatorV2Mock(vrfCoordinator).addConsumer(
            subId,
            consumerContract
        );
        vm.stopBroadcast();
        // // Here you would call the function to add a consumer to the subscription on the VRF coordinator
        // // For example, if the coordinator has a function like addConsumer(uint64 subId, address consumer), you would call it here with the appropriate subscription ID and consumer contract address.
        console.log("Consumer added to subscription:", consumerContract);
    }

    function run() public {
        address mostrecentlyDeployed = DevOpsTools.get_most_recent_deployment(
            "Raffle",
            block.chainid
        );
        addConsumerUsingConfig(mostrecentlyDeployed);
    }
}
