# Smart Contract Lottery

A provably fair raffle system built with Foundry, using Chainlink VRF for verifiable randomness and Chainlink Automation for trustless execution.

## What I Built

- Decentralized lottery with no admin intervention
- Chainlink VRF v2 for tamper-proof randomness
- Chainlink Automation for automatic winner selection
- Custom errors for gas efficiency
- Full test suite

## Tech Stack

- Solidity 0.8.19
- Foundry (Forge, Cast, Anvil)
- Chainlink VRF v2
- Chainlink Automation

## How It Works

1. Players enter by paying entrance fee
2. After interval passes, Chainlink Automation triggers winner selection
3. Chainlink VRF provides random number
4. Winner is picked and receives entire pot

## Usage

### Build
```bash
forge build
```

### Test
```bash
forge test
```

### Deploy (Local)
```bash
# Terminal 1
anvil

# Terminal 2
forge script script/DeployRaffle.s.sol:DeployRaffle --rpc-url http://127.0.0.1:8545 --private-key <PRIVATE_KEY> --broadcast
```

### Interact
```bash
# Enter raffle
cast send <CONTRACT> "enterRaffle()" --value 0.01ether --rpc-url http://localhost:8545 --private-key <KEY>

# Check players
cast call <CONTRACT> "getPlayersLength()" --rpc-url http://localhost:8545

# Check raffle state
cast call <CONTRACT> "getRaffleState()" --rpc-url http://localhost:8545
```

## Lessons Learned

- Chainlink VRF for provably fair randomness
- Chainlink Automation for decentralized execution
- Enum states for contract flow control
- Custom errors save gas vs require strings
- Events for frontend indexing

## Author

Neo Maredi