// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Script, console} from "forge-std/Script.sol";
import {Raffle} from "../src/Raffle.sol";

contract DeployRaffle is Script {
    // Default config for local testing
    uint256 constant ENTRANCE_FEE = 0.01 ether;
    uint256 constant INTERVAL = 30;
    uint32 constant CALLBACK_GAS_LIMIT = 500000;

    function run() external returns (Raffle) {
        vm.startBroadcast();
        
        Raffle raffle = new Raffle(
            ENTRANCE_FEE,
            INTERVAL,
            address(1),     // mock VRF coordinator for local
            bytes32(0),     // mock gas lane
            0,              // mock subscription ID
            CALLBACK_GAS_LIMIT
        );
        
        console.log("Raffle deployed at:", address(raffle));
        console.log("Entrance fee:", ENTRANCE_FEE);
        console.log("Interval:", INTERVAL);
        
        vm.stopBroadcast();
        return raffle;
    }
}