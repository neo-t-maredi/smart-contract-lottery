// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

// Chainlink VRF for verifiable randomness
import {VRFConsumerBaseV2Plus} from "@chainlink/contracts/src/v0.8/vrf/dev/VRFConsumerBaseV2Plus.sol";
import {VRFV2PlusClient} from "@chainlink/contracts/src/v0.8/vrf/dev/libraries/VRFV2PlusClient.sol";

/**
 * @title Raffle
 * @author Neo Maredi
 * @notice A provably fair lottery using Chainlink VRF and Automation
 */
contract Raffle is VRFConsumerBaseV2Plus {
    // Custom errors - cheaper than require strings
    error Raffle__NotEnoughEthSent();
    error Raffle__TransferFailed();
    error Raffle__NotOpen();
    error Raffle__UpkeepNotNeeded(uint256 balance, uint256 playersLength, uint256 raffleState);

    // Raffle states - OPEN accepts entries, CALCULATING waits for random number
    enum RaffleState {
        OPEN,
        CALCULATING
    }

    // Chainlink VRF constants
    uint16 private constant REQUEST_CONFIRMATIONS = 3;  // Blocks to wait before VRF responds
    uint32 private constant NUM_WORDS = 1;              // We only need 1 random number

    // Chainlink VRF config - set once at deployment
    uint256 private immutable i_subscriptionId;    // Your VRF subscription ID
    bytes32 private immutable i_keyHash;           // Gas lane key hash
    uint32 private immutable i_callbackGasLimit;   // Max gas for fulfillRandomWords

    // Lottery config
    uint256 private immutable i_entranceFee;  // Cost to enter raffle
    uint256 private immutable i_interval;     // Time between raffles in seconds

    // Lottery state - changes during contract lifetime
    address payable[] private s_players;    // Current entrants
    uint256 private s_lastTimeStamp;        // When last raffle ended
    address private s_recentWinner;         // Most recent winner
    RaffleState private s_raffleState;      // Current state

    // Events for frontend/indexing
    event EnteredRaffle(address indexed player);
    event WinnerPicked(address indexed winner);
    event RequestedRaffleWinner(uint256 indexed requestId);

    constructor(
        uint256 entranceFee,
        uint256 interval,
        address vrfCoordinator,
        bytes32 gasLane,
        uint256 subscriptionId,
        uint32 callbackGasLimit
    ) VRFConsumerBaseV2Plus(vrfCoordinator) {
        i_entranceFee = entranceFee;
        i_interval = interval;
        i_keyHash = gasLane;
        i_subscriptionId = subscriptionId;
        i_callbackGasLimit = callbackGasLimit;
        s_lastTimeStamp = block.timestamp;
        s_raffleState = RaffleState.OPEN;
    }

    // Pay entrance fee to join the raffle
    function enterRaffle() external payable {
        if (msg.value < i_entranceFee) revert Raffle__NotEnoughEthSent();
        if (s_raffleState != RaffleState.OPEN) revert Raffle__NotOpen();
        
        s_players.push(payable(msg.sender));
        emit EnteredRaffle(msg.sender);
    }

    // Chainlink Automation calls this to check if it's time to pick a winner
    // Returns true when: enough time passed, raffle is open, has players, has balance
    function checkUpkeep(bytes memory) public view returns (bool upkeepNeeded, bytes memory) {
        bool timeHasPassed = (block.timestamp - s_lastTimeStamp) >= i_interval;
        bool isOpen = s_raffleState == RaffleState.OPEN;
        bool hasBalance = address(this).balance > 0;
        bool hasPlayers = s_players.length > 0;
        upkeepNeeded = timeHasPassed && isOpen && hasBalance && hasPlayers;
        return (upkeepNeeded, "");
    }

    // Chainlink Automation calls this to trigger winner selection
    // Requests random number from VRF - fulfillRandomWords gets called back
    function performUpkeep(bytes calldata) external {
        (bool upkeepNeeded,) = checkUpkeep("");
        if (!upkeepNeeded) {
            revert Raffle__UpkeepNotNeeded(address(this).balance, s_players.length, uint256(s_raffleState));
        }
        
        s_raffleState = RaffleState.CALCULATING;
        
        // Request random number from Chainlink VRF
        uint256 requestId = s_vrfCoordinator.requestRandomWords(
            VRFV2PlusClient.RandomWordsRequest({
                keyHash: i_keyHash,
                subId: i_subscriptionId,
                requestConfirmations: REQUEST_CONFIRMATIONS,
                callbackGasLimit: i_callbackGasLimit,
                numWords: NUM_WORDS,
                extraArgs: VRFV2PlusClient._argsToBytes(VRFV2PlusClient.ExtraArgsV1({nativePayment: false}))
            })
        );
        
        emit RequestedRaffleWinner(requestId);
    }

    // Chainlink VRF calls this with the random number
    // Picks winner using modulo, resets raffle, sends prize
    function fulfillRandomWords(uint256, uint256[] calldata randomWords) internal override {
        // Pick winner: random number mod players length gives index
        uint256 indexOfWinner = randomWords[0] % s_players.length;
        address payable winner = s_players[indexOfWinner];
        
        // Update state
        s_recentWinner = winner;
        s_raffleState = RaffleState.OPEN;
        s_players = new address payable[](0);
        s_lastTimeStamp = block.timestamp;
        
        emit WinnerPicked(winner);
        
        // Send prize to winner
        (bool success,) = winner.call{value: address(this).balance}("");
        if (!success) revert Raffle__TransferFailed();
    }

    // Getter functions for frontend/testing
    function getEntranceFee() external view returns (uint256) {
        return i_entranceFee;
    }

    function getRaffleState() external view returns (RaffleState) {
        return s_raffleState;
    }

    function getPlayer(uint256 index) external view returns (address) {
        return s_players[index];
    }

    function getPlayersLength() external view returns (uint256) {
        return s_players.length;
    }

    function getRecentWinner() external view returns (address) {
        return s_recentWinner;
    }

    function getLastTimeStamp() external view returns (uint256) {
        return s_lastTimeStamp;
    }
}