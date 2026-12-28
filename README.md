# AgentNet DAO (`ANDAO`) & Timelocked Governance Treasury

Exploit-resistant, checkpoint-verified ERC-20 governance token and decentralized treasury deployed on **Base Sepolia** (Chain ID: `84532`).

## Contracts Architecture

1. **`ANDAOToken.sol`**:
   - Historical checkpointing (`_writeCheckpoint`, `getPriorVotes`) prevents flash-loan or transfer-and-vote double voting attacks.
   - Standard ERC-20 compliance with initial supply distribution to founding contributors.

2. **`DAOTreasury.sol`**:
   - Snapshot voting at proposal block (`p.snapshotBlock = block.number - 1`).
   - Two-phase execution: `queueProposal` initiates a verified timelock delay, followed by `executeProposal`.
   - CEI (Checks-Effects-Interactions) + reentrancy protection (`nonReentrant`).
   - Quorum and majority checks enforced on-chain.

## Verification & Deployment
- Network: Base Sepolia (Chain ID: 84532)
- Explorer: [https://sepolia.basescan.org](https://sepolia.basescan.org)
