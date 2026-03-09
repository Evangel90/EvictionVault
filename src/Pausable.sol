// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./Multi_Ownable.sol";

abstract contract Pausable is MultiOwnable {
    bool public paused;

    event Paused(address indexed by);
    event Unpaused(address indexed by);

    error ContractPaused();
    error ContractNotPaused();

    modifier whenNotPaused() {
        if (paused) revert ContractPaused();
        _;
    }

    modifier whenPaused() {
        if (!paused) revert ContractNotPaused();
        _;
    }

    function pause() external onlyOwner whenNotPaused {
        paused = true;
        emit Paused(msg.sender);
    }

    function unpause() external onlyMultisig whenPaused {
        paused = false;
        emit Unpaused(msg.sender);
    }
}
