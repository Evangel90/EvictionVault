# Eviction Vault

A secure, multi-signature vault with timelock execution and Merkle-proof based airdrop functionality.

## Features

- **Multi-Signature Security**: Requires a threshold of owners to confirm transactions before execution.
- **Timelock**: Enforces a mandatory waiting period (`TIMELOCK_DURATION`) between confirmation and execution.
- **Merkle Airdrop**: Efficient allowlisting for ETH claims using Merkle proofs.
- **Emergency Pause**: Individual owners can pause; unpausing requires multisig consensus.

## Contract State

The vault maintains a clear separation of roles between general users and owners.

### State Variables
- `owners`: An array of addresses with administrative privileges.
- `threshold`: The number of owner confirmations required to execute a transaction.
- `transactions`: A mapping that stores all proposed multisig transactions.
- `balances`: A mapping that tracks ETH deposited by individual users.
- `merkleRoot`: The root hash of the Merkle tree for airdrop claims.
- `paused`: A boolean flag that can halt most contract functions in an emergency.

### Core Functions

#### Public User Functions
- `deposit()`: Allows any user to deposit ETH into the vault, crediting their personal balance.
- `withdraw(uint256 amount)`: Allows a user to withdraw ETH from their personal balance.
- `claim(bytes32[] calldata proof, uint256 amount)`: Allows a whitelisted user to claim their airdrop allocation by providing a valid Merkle proof.
- `receive()`: Fallback function to receive ETH directly, crediting the sender's balance.

#### Owner-Only Functions
- `submitTransaction(...)`: Allows an owner to propose a new transaction for execution.
- `confirmTransaction(uint256 txId)`: Allows an owner to confirm a pending transaction. Once the `threshold` is met, the timelock begins.
- `executeTransaction(uint256 txId)`: Executes a fully confirmed transaction after its timelock has expired.
- `pause()`: Allows any single owner to immediately pause the contract.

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
