# Eviction Vault

A secure, multi-signature vault with timelock execution and Merkle-proof based airdrop functionality.

## Features

- **Multi-Signature Security**: Requires a threshold of owners to confirm transactions before execution.
- **Timelock**: Enforces a mandatory waiting period (`TIMELOCK_DURATION`) between confirmation and execution.
- **Merkle Airdrop**: Efficient allowlisting for ETH claims using Merkle proofs.
- **Emergency Pause**: Individual owners can pause; unpausing requires multisig consensus.

## Security Improvements & Audit Fixes

The contract has been refactored to address critical vulnerabilities:

1.  **Critical Access Control**:
    - `setMerkleRoot`: Now restricted to `onlyMultisig` (requires consensus).
    - `emergencyWithdrawAll`: Removed entirely to prevent rug pulls.

2.  **Operational Security**:
    - **Split Pause/Unpause**: Any owner can pause (emergency stop), but only the multisig can unpause (consensus required).
    - **Timelock Hardening**: Execution timer is strictly reset when the confirmation threshold is reached.

3.  **Fund Safety**:
    - **Phishing Protection**: Accounting now uses `msg.sender` instead of `tx.origin`.
    - **Smart Wallet Support**: Replaced `.transfer()` with `call` to support smart contract recipients, protected by `ReentrancyGuard`.
