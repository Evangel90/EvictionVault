// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

abstract contract MultiOwnable {
    address[] public owners;
    mapping(address => bool) public isOwner;

    uint256 public threshold;

    event OwnerAdded(address indexed owner);
    event ThresholdChanged(uint256 newThreshold);

    error NotOwner();
    error NotSelf();
    error ZeroAddress();
    error InvalidThreshold();
    error NoOwners();
    error DuplicateOwner();

    modifier onlyOwner() {
        if (!isOwner[msg.sender]) revert NotOwner();
        _;
    }

    modifier onlyMultisig() {
        if (msg.sender != address(this)) revert NotSelf();
        _;
    }

    function _initOwners(
        address[] memory _owners,
        uint256 _threshold
    ) internal {
        if (_owners.length == 0) revert NoOwners();
        if (_threshold == 0 || _threshold > _owners.length)
            revert InvalidThreshold();

        for (uint256 i; i < _owners.length; ++i) {
            address o = _owners[i];
            if (o == address(0)) revert ZeroAddress();
            if (isOwner[o]) revert DuplicateOwner();
            isOwner[o] = true;
            owners.push(o);
            emit OwnerAdded(o);
        }
        threshold = _threshold;
        emit ThresholdChanged(_threshold);
    }
}
