# Arc USDC Vault

ERC-4626 tokenized vault for native USDC on Arc Testnet, with an agent-yield deposit path for Multi-Agent Orchestrator integration.

## Overview

ArcUSDCVault implements the [ERC-4626](https://eips.ethereum.org/EIPS/eip-4626) Tokenized Vault Standard on top of Arc Testnet's native USDC. Depositors receive `avUSDC` shares representing proportional ownership of the vault's underlying USDC. The owner can inject yield directly, increasing the value of all outstanding shares without minting new ones.

## Contract

| Field | Value |
|-------|-------|
| Network | Arc Testnet |
| Chain ID | 5042002 |
| Contract | [`0x6C13dA317B65474299F6fDee02daDd6626Eb2BFe`](https://testnet.arcscan.app/address/0x6C13dA317B65474299F6fDee02daDd6626Eb2BFe) |
| Underlying asset | Arc Testnet USDC (`0x3600000000000000000000000000000000000000`) |
| Share token | Arc USDC Vault Share (`avUSDC`) |

## Features

- **Standard ERC-4626 deposit/withdraw/redeem** — compatible with any ERC-4626 tooling
- **Owner-injected yield** (`depositYield`) — increases share value for all holders proportionally
- **Agent-yield deposits** (`depositForAgent`) — lets a Multi-Agent Orchestrator route mission payouts directly into yield-bearing vault shares, tagged with a mission ID for on-chain traceability

## Usage

### Deposit

```solidity
usdc.approve(address(vault), amount);
vault.deposit(amount, receiver);
```

### Withdraw

```solidity
vault.withdraw(assets, receiver, owner);
```

### Owner: inject yield

```solidity
usdc.approve(address(vault), yieldAmount);
vault.depositYield(yieldAmount);
```

### Agent-tagged deposit (for orchestrator integration)

```solidity
usdc.approve(address(vault), amount);
vault.depositForAgent(agentAddress, missionId, amount);
```

## Development

```bash
forge install
forge build
forge test
```

## Deployment

```bash
forge script script/Deploy.s.sol --rpc-url https://rpc.testnet.arc.network --broadcast
```

## Live Verification

A real deposit was made and verified on Arc Testnet:
- Approve tx: [`0x5889cee1...`](https://testnet.arcscan.app/tx/0x5889cee125030d6fb092926689b14c684a6dbe0a01b51edb354c19b64e7e40ee)
- Deposit tx: [`0x3db09d1f...`](https://testnet.arcscan.app/tx/0x3db09d1f8cdc5f1506a48420c92bb6ee4fa6c90c31a6ab4441b41c92c2dc9c5d)
- Result: 5 USDC deposited, 5,000,000 avUSDC shares minted (1:1 first-deposit ratio)

## Test Coverage

13/13 tests passing, covering:
- Initial state, deposit, withdraw, redeem
- Multiple depositors with proportional shares
- Yield injection increasing share value
- Yield benefiting only existing holders (not new depositors)
- Access control on `depositYield`
- Agent-tagged deposits and event emission
- Full deposit → yield → redeem cycle

## License

MIT
