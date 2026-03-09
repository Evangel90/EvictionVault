// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./Multi_Ownable.sol";
import "./Pausable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";

contract EvictionVault is MultiOwnable, Pausable, ReentrancyGuard {
    struct Transaction {
        address to;
        uint256 value;
        bytes data;
        bool executed;
        uint256 confirmations;
        uint256 submissionTime;
        uint256 executionTime;
    }

    uint256 public txCount;
    mapping(uint256 => mapping(address => bool)) public confirmed;
    mapping(uint256 => Transaction) public transactions;
    mapping(address => uint256) public balances;
    bytes32 public merkleRoot;
    mapping(address => bool) public claimed;
    uint256 public totalVaultValue;
    uint256 public constant TIMELOCK_DURATION = 1 hours;

    event Deposit(address indexed depositor, uint256 amount);
    event Withdrawal(address indexed withdrawer, uint256 amount);
    event Submission(uint256 indexed txId);
    event Confirmation(uint256 indexed txId, address indexed owner);
    event Execution(uint256 indexed txId);
    event MerkleRootSet(bytes32 indexed newRoot);
    event Claim(address indexed claimant, uint256 amount);

    constructor(address[] memory _owners, uint _threshold) payable{
        _initOwners(_owners, _threshold);
        if (msg.value > 0) {
            // Credit deployer for any ETH sent at construction.
            balances[msg.sender] += msg.value;
            totalVaultValue += msg.value;
            emit Deposit(msg.sender, msg.value);
        }
    }

    receive() external payable {
        balances[msg.sender] += msg.value;
        totalVaultValue += msg.value;
        emit Deposit(msg.sender, msg.value);
    }

    function deposit() external payable {
        balances[msg.sender] += msg.value;
        totalVaultValue += msg.value;
        emit Deposit(msg.sender, msg.value);
    }

    function withdraw(uint256 amount) external whenNotPaused nonReentrant {
        require(balances[msg.sender] >= amount, "EvictionVault: insufficient balance");
        balances[msg.sender] -= amount;
        totalVaultValue      -= amount;
        (bool success,) = msg.sender.call{value: amount}("");
        require(success, "EvictionVault: execution failed");
        emit Withdrawal(msg.sender, amount);
    }

    function submitTransaction(
        address to,
        uint256 value,
        bytes calldata data
    ) external whenNotPaused onlyOwner returns (uint256 txId) {
        txId = txCount++;
        transactions[txId] = Transaction({
            to:             to,
            value:          value,
            data:           data,
            executed:       false,
            confirmations:  1,
            submissionTime: block.timestamp,
            executionTime:  0
        });
        confirmed[txId][msg.sender] = true;

        // If threshold == 1 the submission alone unlocks execution.
        if (threshold == 1) {
            _setExecutionTime(txId);
        }
        emit Submission(txId);
    }

    function confirmTransaction(uint256 txId) external whenNotPaused onlyOwner {
        Transaction storage txn = transactions[txId];
        require(!txn.executed,               "EvictionVault: already executed");
        require(!confirmed[txId][msg.sender], "EvictionVault: already confirmed");

        confirmed[txId][msg.sender] = true;
        txn.confirmations++;

        // FIX #6: recalculate executionTime every time threshold is reached.
        if (txn.confirmations == threshold) {
            _setExecutionTime(txId);
        }
        emit Confirmation(txId, msg.sender);
    }

    function executeTransaction(uint256 txId) external nonReentrant {
        Transaction storage txn = transactions[txId];
        require(txn.confirmations >= threshold, "EvictionVault: below threshold");
        require(!txn.executed,                  "EvictionVault: already executed");
        require(txn.executionTime > 0,          "EvictionVault: timelock not set");
        require(block.timestamp >= txn.executionTime, "EvictionVault: timelock active");

        txn.executed = true;
        (bool success,) = txn.to.call{value: txn.value}(txn.data);
        require(success, "EvictionVault: execution failed");
        emit Execution(txId);
    }

    function setMerkleRoot(bytes32 root) external onlyMultisig {
        merkleRoot = root;
        emit MerkleRootSet(root);
    }

    function claim(bytes32[] calldata proof, uint256 amount) external whenNotPaused nonReentrant {
        bytes32 leaf     = keccak256(abi.encodePacked(msg.sender, amount));
        bytes32 computed = MerkleProof.processProof(proof, leaf);
        require(computed == merkleRoot,   "EvictionVault: invalid proof");
        require(!claimed[msg.sender],     "EvictionVault: already claimed");

        claimed[msg.sender] = true;
        totalVaultValue    -= amount;
        (bool success,) = msg.sender.call{value: amount}("");
        require(success, "EvictionVault: claim transfer failed");
        emit Claim(msg.sender, amount);
    }

    function _setExecutionTime(uint256 txId) private {
        transactions[txId].executionTime = block.timestamp + TIMELOCK_DURATION;
    }

}