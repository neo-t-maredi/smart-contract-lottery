// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test, console} from "forge-std/Test.sol";
import {Raffle} from "../src/Raffle.sol";

contract RaffleTest is Test {
    Raffle public raffle;
    
    address public PLAYER = makeAddr("player");
    uint256 public constant STARTING_BALANCE = 10 ether;
    uint256 public constant ENTRANCE_FEE = 0.01 ether;
    uint256 public constant INTERVAL = 30; // 30 seconds

     // Event for testing
    event EnteredRaffle(address indexed player);

    function setUp() public {
        // Deploy with mock values for local testing
        raffle = new Raffle(
            ENTRANCE_FEE,
            INTERVAL,
            address(1),         // mock VRF coordinator
            bytes32(0),         // mock gas lane
            0,                  // mock subscription ID
            500000              // callback gas limit
        );
        vm.deal(PLAYER, STARTING_BALANCE);
    }

    // Test entering raffle works
    function test_EnterRaffle() public {
        vm.prank(PLAYER);
        raffle.enterRaffle{value: ENTRANCE_FEE}();
        
        assertEq(raffle.getPlayer(0), PLAYER);
        assertEq(raffle.getPlayersLength(), 1);
    }

    // Test entering without enough ETH reverts
    function test_RevertWhenNotEnoughEth() public {
        vm.prank(PLAYER);
        vm.expectRevert(Raffle.Raffle__NotEnoughEthSent.selector);
        raffle.enterRaffle{value: 0.001 ether}();
    }

    // Test raffle state starts open
    function test_RaffleStartsOpen() public view {
        assert(raffle.getRaffleState() == Raffle.RaffleState.OPEN);
    }

    // Test entrance fee is set correctly
    function test_EntranceFee() public view {
        assertEq(raffle.getEntranceFee(), ENTRANCE_FEE);
    }

    // Test checkUpkeep returns false when no players
    function test_CheckUpkeepReturnsFalseWithNoPlayers() public view {
        (bool upkeepNeeded,) = raffle.checkUpkeep("");
        assertEq(upkeepNeeded, false);
    }

    // Test checkUpkeep returns false when not enough time passed
    function test_CheckUpkeepReturnsFalseWhenNotEnoughTime() public {
        vm.prank(PLAYER);
        raffle.enterRaffle{value: ENTRANCE_FEE}();
        
        (bool upkeepNeeded,) = raffle.checkUpkeep("");
        assertEq(upkeepNeeded, false);
    }

    // Test checkUpkeep returns true when all conditions met
    function test_CheckUpkeepReturnsTrueWhenAllConditionsMet() public {
        vm.prank(PLAYER);
        raffle.enterRaffle{value: ENTRANCE_FEE}();
        
        // Warp time forward past interval
        vm.warp(block.timestamp + INTERVAL + 1);
        vm.roll(block.number + 1);
        
        (bool upkeepNeeded,) = raffle.checkUpkeep("");
        assertEq(upkeepNeeded, true);
    }

    // Test multiple players can enter
    function test_MultiplePlayersCanEnter() public {
        address player2 = makeAddr("player2");
        address player3 = makeAddr("player3");
        vm.deal(player2, STARTING_BALANCE);
        vm.deal(player3, STARTING_BALANCE);

        vm.prank(PLAYER);
        raffle.enterRaffle{value: ENTRANCE_FEE}();
        
        vm.prank(player2);
        raffle.enterRaffle{value: ENTRANCE_FEE}();
        
        vm.prank(player3);
        raffle.enterRaffle{value: ENTRANCE_FEE}();

        assertEq(raffle.getPlayersLength(), 3);
    }

    // Test emits event on entry
    function test_EmitsEventOnEntry() public {
        vm.prank(PLAYER);
        vm.expectEmit(true, false, false, false, address(raffle));
        emit EnteredRaffle(PLAYER);
        raffle.enterRaffle{value: ENTRANCE_FEE}();
    }
}