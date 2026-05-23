// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import {Test} from "forge-std/Test.sol";

import {Raffle} from "../../src/Raffle.sol";
import {HelperConfig} from "../../script/HelperConfig.s.sol";
import {DeployRaffle} from "../../script/DeployRaffle.s.sol";
import {VRFCoordinatorV2Interface} from "@chainlink/contracts/src/v0.8/vrf/interfaces/VRFCoordinatorV2Interface.sol";
import {VRFCoordinatorV2Mock} from "@chainlink/contracts/src/v0.8/vrf/mocks/VRFCoordinatorV2Mock.sol";
import {Vm} from "forge-std/Vm.sol";

// import {}

contract TestRaffle is Test {
    event RaffledEnter(address indexed player);
    // Raffle raffle = new Raffle;
    Raffle public raffle;
    HelperConfig public helperConfig;

    uint256 entranceFee;
    uint256 interval;
    address vrfCoordinator;
    bytes32 gasLane;
    uint64 subscriptionId;
    uint32 callbackGasLimit;

    address public PLAYER = makeAddr("player");
    uint256 public constant STARTING_USER_BALANCE = 10 ether;

    // this modifier is used to avoid repeating the same code in multiple test functions, it will be used in the test functions that require the same setup, in this case, entering the raffle and warping time to make sure the upkeep is needed
    modifier Allused() {
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();
        vm.warp(block.timestamp + interval + 1);
        vm.roll(block.number + 1);

        _;
    }

    function setUp() external {
        DeployRaffle deployer = new DeployRaffle();
        (raffle, helperConfig) = deployer.deployContract();
        HelperConfig.NetworkConfig memory networkConfig = helperConfig
            .getConfig();
        entranceFee = networkConfig.entranceFee;
        interval = networkConfig.interval;
        vrfCoordinator = networkConfig.vrfCoordinator;
        gasLane = networkConfig.gasLane;
        subscriptionId = networkConfig.subscriptionId;
        callbackGasLimit = networkConfig.callbackGasLimit;
        // this is to give the player a balance to enter the raffle
        vm.deal(PLAYER, STARTING_USER_BALANCE);
    }

    function testRaffleInitializeOpen() public view {
        assertEq(
            uint256(raffle.getRaffleState()),
            uint256(Raffle.RaffleState.OPEN)
        );
    }

    function testEntranceFeeIsCorrect() public view {
        assertEq(raffle.getEntrancefee(), entranceFee);
    }

    function testRevertWhenNotEnoughETH() public {
        vm.prank(PLAYER);
        vm.expectRevert(Raffle.NotEnoughEth.selector);
        raffle.enterRaffle{value: 0}();
    }

    function testPlayerIsRecordedWhenTheyEnter() public {
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();

        address playerRecorded = raffle.getPlayer(0);
        assertEq(playerRecorded, PLAYER);
    }

    function testCheckUpkeepReturnsFalseIfNoBalance() public {
        (bool upkeepNeeded, ) = raffle.checkUpkeep("");
        assertEq(upkeepNeeded, false);
    }

    function testEmitEventOnEnter() public {
        vm.deal(PLAYER, STARTING_USER_BALANCE); // make sure funded
        vm.prank(PLAYER);
        // this is a way to emit event in test
        // vm.expectEmit is a foundry cheat code the true means we care about that indexed parameter, the false means we don't care about that parameter i.e the indexed parameter is the player address and we care about it, the other parameters are not indexed so we don't care about them
        vm.expectEmit(true, false, false, false);
        emit RaffledEnter(PLAYER);

        raffle.enterRaffle{value: entranceFee}();
    }

    function testCantEnterWhenRaffleIsCalculating() public Allused {
        raffle.performUpkeep("");

        vm.prank(PLAYER);
        vm.expectRevert();
        raffle.enterRaffle{value: entranceFee}();
    }

    function testperformUpkeepCanRunIfCheckUpkeepisTrue() public Allused {
        // (bool upkeepNeeded, ) = raffle.checkUpkeep("");
        // assertEq(upkeepNeeded, true);

        raffle.performUpkeep("");
    }

    function testperformUpkeepRevertsIfCheckUpKeepisFalse() public {
        uint256 currentBalance = 0;
        uint256 numPlayers = 0;
        Raffle.RaffleState raffleState = raffle.getRaffleState();
        vm.prank(PLAYER);
        raffle.enterRaffle{value: entranceFee}();
        currentBalance = address(raffle).balance;
        numPlayers = raffle.getNumberOfPlayers();

        vm.expectRevert(
            abi.encodeWithSelector(
                Raffle.Raffle__UpkeepNotNeeded.selector,
                currentBalance,
                numPlayers,
                raffleState
            )
        );
        raffle.performUpkeep("");
    }

    function testFulfilRandomwordsCanOnlyBeCalledAfterPerformUpkeep(
        uint256 randomRequestId
    ) public Allused {
        vm.expectRevert();
        VRFCoordinatorV2Mock(vrfCoordinator).fulfillRandomWords(
            randomRequestId,
            address(raffle)
        );
        // raffle.fulfillRandomWords(0, new uint256[](1));
    }

    function testFulfilRandomWordsPickWinnerResetAndSendMoney() public Allused {
        uint256 additionalEntrants = 5;
        uint256 startingIndex = 1; // since the first player is already added in the Allused modifier
        address expectedWinner = address(uint160(PLAYER) + 5);

        for (
            uint256 i = startingIndex;
            i < startingIndex + additionalEntrants;
            i++
        ) {
            address newPlayer = address(uint160(PLAYER) + uint160(i));

            hoax(newPlayer, STARTING_USER_BALANCE);

            raffle.enterRaffle{value: entranceFee}();
        }

        uint256 startingTimestamp = raffle.getLastTimeStamp();
        uint256 startingBalance = expectedWinner.balance;
        vm.recordLogs();
        raffle.performUpkeep("");
        Vm.Log[] memory entries = vm.getRecordedLogs();
        // bytes32 requestId = entries[i].topics[1];
        // bytes32 requestId = entries[1].topics[1];
        // bytes32 requestId = entries[0].topics[1];
        bytes32 requestId = entries[0].topics[2];
        VRFCoordinatorV2Mock(vrfCoordinator).fulfillRandomWords(
            uint256(requestId),
            address(raffle)
        );

        address recenrwinner = raffle.getRecentWinner();
        Raffle.RaffleState raffleState = raffle.getRaffleState();
        uint256 endingBalance = recenrwinner.balance;
        uint256 endingTimestamp = raffle.getLastTimeStamp();
        uint256 prize = entranceFee * (additionalEntrants + 1);
        assertEq(recenrwinner, expectedWinner);
        // assertEq(raffleState, Raffle.RaffleState.OPEN);
        assertEq(uint256(raffleState), uint256(Raffle.RaffleState.OPEN));
        assertEq(endingBalance, startingBalance + prize);
        assert(endingTimestamp > startingTimestamp);
    }
}
