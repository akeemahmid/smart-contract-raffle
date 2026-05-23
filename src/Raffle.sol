// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
// import {VRFConsumerBaseV2} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2.sol";
import {VRFConsumerBaseV2} from "@chainlink/contracts/src/v0.8/vrf/VRFConsumerBaseV2.sol";
import {VRFCoordinatorV2Interface} from "@chainlink/contracts/src/v0.8/vrf/interfaces/VRFCoordinatorV2Interface.sol";

// import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

/**
 * @title Smart Contract lopttery
 * @author Hakimi
 * @notice This contract is used for creating a raffle
 * @dev I'm implementing chainlink VRF
 */

contract Raffle is VRFConsumerBaseV2 {
    error NotEnoughEth();
    error Raffle__UpkeepNotNeeded(
        uint256 currentBalance,
        uint256 numPlayers,
        uint256 raffleState
    );

    // enum is used for varig state instead of just creating multiple variable
    enum RaffleState {
        OPEN,
        CALCULATING
    }

    uint256 private immutable i_entrancefee;
    uint256 private immutable i_interval;
    uint256 private s_lastTimeStamp;
    address payable[] private s_players;
    bytes32 private immutable i_keyHash;
    VRFCoordinatorV2Interface private immutable i_vrfCoordinator;
    uint64 private immutable i_subId;
    uint16 private immutable i_requestConfirmations = 3;
    uint32 private immutable i_callbackGasLimit;
    uint32 private immutable i_numWords = 1;
    address private s_recentWinner;
    RaffleState private s_raffleState;

    // Events

    event RaffledEnter(address indexed player);
    event RecentWinner(address indexed winner);

    constructor(
        uint256 entrancefee,
        uint256 interval,
        address vrfCoordinator,
        bytes32 gaslane,
        uint64 subId,
        uint32 callbackGasLimit
    ) VRFConsumerBaseV2(vrfCoordinator) {
        i_entrancefee = entrancefee;
        i_interval = interval;
        s_lastTimeStamp = block.timestamp;
        i_keyHash = gaslane;
        i_subId = subId;
        i_callbackGasLimit = callbackGasLimit;
        i_vrfCoordinator = VRFCoordinatorV2Interface(vrfCoordinator);

        s_raffleState = RaffleState.OPEN;
    }

    function enterRaffle() public payable {
        // require(msg.value != i_entrancefee, "Not enough eth ")
        if (msg.value < i_entrancefee) {
            revert NotEnoughEth();
        }
        if (s_raffleState != RaffleState.OPEN) {
            revert("Raffle is not open");
        }
        // We have to check this two criteria before we add the player to the raffle, if the player has sent enough eth and if the raffle is open

        s_players.push(payable(msg.sender));
        emit RaffledEnter(msg.sender);
    }

    function checkUpkeep(
        bytes memory /* checkData*/
    ) public view returns (bool upkeepNeeded, bytes memory /* performData */) {
        bool isOpen = (s_raffleState == RaffleState.OPEN);
        bool timePassed = ((block.timestamp - s_lastTimeStamp) > i_interval);
        bool hasPlayers = (s_players.length > 0);
        bool hasBalance = (address(this).balance > 0);
        upkeepNeeded = (isOpen && timePassed && hasPlayers && hasBalance);
        return (upkeepNeeded, "");
    }

    // performUpkeep is to like generate the random numbers but we need to meet the criteria in checkupkeep before executing

    function performUpkeep(bytes calldata /* checkData */) external {
        // Here we check if the time interval has passed and then we pick a random winner using chainlink VRF
        // if (block.timestamp - s_lastTimeStamp < i_interval) {
        //     revert("Interval time has not passed yet");
        // }
        (bool upkeepNeeded, ) = checkUpkeep(bytes(""));
        if (!upkeepNeeded) {
            revert Raffle__UpkeepNotNeeded(
                address(this).balance,
                s_players.length,
                uint256(s_raffleState)
            );
        }
        s_raffleState = RaffleState.CALCULATING;

        // uint256 requestID = s_vrfCoordinator.requestRandomWords(
        //     VRFV2PlusClient.RandomWordsRequest({
        //         keyHash: i_keyHash,
        //         subId: i_subId,
        //         requestConfirmations: i_requestConfirmations,
        //         callbackGasLimit: i_callbackGasLimit,
        //         numWords: i_numWords,
        //         extraArgs: VRFV2PlusClient._argsToBytes(
        //             VRFV2PlusClient.ExtraArgsV1({nativePayment: true})
        //         ) // new parameter
        //     })
        // );
        uint256 requestID = i_vrfCoordinator.requestRandomWords(
            i_keyHash,
            i_subId,
            i_requestConfirmations,
            i_callbackGasLimit,
            i_numWords
        );
    }

    function fulfillRandomWords(
        uint256 requestId,
        uint256[] memory randomWords
    ) internal override {
        uint256 indexOfWinner = randomWords[0] % s_players.length;
        address payable recentWinner = s_players[indexOfWinner];
        s_recentWinner = recentWinner;
        // recentWinner.transfer(address(this).balance);
        s_raffleState = RaffleState.OPEN;
        s_players = new address payable[](0);
        s_lastTimeStamp = block.timestamp;
        (bool success, ) = recentWinner.call{value: address(this).balance}("");
        if (!success) {
            revert("Transfer failed");
        }
        emit RecentWinner(recentWinner);
    }

    // getters function?

    function getEntrancefee() public view returns (uint256) {
        return i_entrancefee;
    }

    function getRaffleState() public view returns (RaffleState) {
        return s_raffleState;
    }

    function getPlayer(uint256 index) public view returns (address) {
        return s_players[index];
    }

    function getNumberOfPlayers() public view returns (uint256) {
        return s_players.length;
    }

    function getRecentWinner() public view returns (address) {
        return s_recentWinner;
    }

    function getLastTimeStamp() public view returns (uint256) {
        return s_lastTimeStamp;
    }

    function getInterval() public view returns (uint256) {
        return i_interval;
    }

    function getRequestConfirmations() public view returns (uint16) {
        return i_requestConfirmations;
    }

    function getCallbackGasLimit() public view returns (uint32) {
        return i_callbackGasLimit;
    }

    function getNumWords() public view returns (uint32) {
        return i_numWords;
    }
    // function getLastTimeStamp
}
