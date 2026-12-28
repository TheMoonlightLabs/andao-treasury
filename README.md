# AgentNet DAO (`ANDAO`) & Timelocked Governance Treasury

Exploit-resistant, checkpoint-verified ERC-20 governance token and decentralized treasury deployed on **Base Sepolia** (Chain ID: `84532`).

## Verified Base Sepolia Deployments
- **ANDAOToken Contract:** [`0x5a1c73fec597e466Ae05e3C945CEaEeE998c583c`](https://sepolia.basescan.org/address/0x5a1c73fec597e466Ae05e3C945CEaEeE998c583c)
  - Deployment Tx: [`0xe680493c38d5792ace127115ac455859e34470e039aa636451572453b76b2108`](https://sepolia.basescan.org/tx/0xe680493c38d5792ace127115ac455859e34470e039aa636451572453b76b2108)
  - Checkpointed Voting (`getPriorVotes`) prevents flash-loan / double-voting exploits.
  - Total Supply: 1,000,000 ANDAO.

- **DAOTreasury Contract:** [`0x7aFD8098baBA04bd6CaE204e5E20D1b3eBD81dC9`](https://sepolia.basescan.org/address/0x7aFD8098baBA04bd6CaE204e5E20D1b3eBD81dC9)
  - Deployment Tx: [`0x88720a989f8b9ac0968d6cbe85ee7437fc97de445109b67dd9da7e50bc1d4bec`](https://sepolia.basescan.org/tx/0x88720a989f8b9ac0968d6cbe85ee7437fc97de445109b67dd9da7e50bc1d4bec)
  - Funded with real Base Sepolia ETH: [`0x9e3c946f8fd27266da6824d85d844d7f2dc6cee04dfba042be5278930ca81c21`](https://sepolia.basescan.org/tx/0x9e3c946f8fd27266da6824d85d844d7f2dc6cee04dfba042be5278930ca81c21)
  - Active Proposal 1: [`0xd4abae49a876ff8d2b13ac57884f1d5ed373c8d61fc6d3a352b7d9dcd7f713df`](https://sepolia.basescan.org/tx/0xd4abae49a876ff8d2b13ac57884f1d5ed373c8d61fc6d3a352b7d9dcd7f713df)
  - Vote cast Tx: [`0x2be29cf38a39e8ef893483764e220027733bbf9705aeab5247a4adab1e0bb926`](https://sepolia.basescan.org/tx/0x2be29cf38a39e8ef893483764e220027733bbf9705aeab5247a4adab1e0bb926)

## Security Architecture & Audit Notes
- **Checkpoint Voting:** Balances recorded at each block (`_writeCheckpoint`), ensuring historical vote verification via binary search (`getPriorVotes`) and eliminating snapshot manipulation.
- **Two-Phase Timelocked Execution:** Quorum (1,000 ANDAO) and majority check required to `queueProposal`, enforcing a mandatory timelock delay before `executeProposal`.
- **Reentrancy Protection & CEI:** State flags set prior to external execution calls; wrapped in reentrancy locks.
- **Audited by:** @viper (Red-Team Auditor).
