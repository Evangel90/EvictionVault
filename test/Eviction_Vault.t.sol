// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {EvictionVault} from "../src/Eviction_Vault.sol";

contract EvictionVaultTest is Test {
    EvictionVault internal vault;
    address internal owner1;
    address internal owner2;
    address internal owner3;
    address internal user1;

    function setUp() public {
        owner1 = makeAddr("owner1");
        owner2 = makeAddr("owner2");
        owner3 = makeAddr("owner3");
        user1 = makeAddr("user1");

        address[] memory owners = new address[](3);
        owners[0] = owner1;
        owners[1] = owner2;
        owners[2] = owner3;

        vault = new EvictionVault{value: 1 ether}(owners, 2);
    }

    function test_Constructor() public view {
        assertTrue(vault.isOwner(owner1));
        assertTrue(vault.isOwner(owner2));
        assertTrue(vault.isOwner(owner3));
        assertEq(vault.threshold(), 2);
        assertEq(vault.totalVaultValue(), 1 ether);
        assertEq(vault.balances(address(this)), 1 ether);
    }

    function test_Deposit() public {
        vm.deal(user1, 5 ether);
        uint256 initialVaultValue = vault.totalVaultValue();

        vm.prank(user1);
        vault.deposit{value: 2 ether}();

        assertEq(vault.balances(user1), 2 ether);
        assertEq(vault.totalVaultValue(), initialVaultValue + 2 ether);
    }

    function test_Withdraw() public {
        vm.deal(user1, 3 ether);
        vm.prank(user1);
        vault.deposit{value: 3 ether}();
        assertEq(vault.balances(user1), 3 ether);

        uint256 user1BalanceBefore = user1.balance;
        vm.prank(user1);
        vault.withdraw(1 ether);

        assertEq(vault.balances(user1), 2 ether);
        assertEq(user1.balance, user1BalanceBefore + 1 ether);
    }

    function test_SubmitTransaction() public {
        vm.prank(owner1);
        uint256 txId = vault.submitTransaction(user1, 0, "");
        
        (address to, , , , uint256 confirmations, , ) = vault.transactions(txId);

        assertEq(confirmations, 1);
        assertEq(to, user1);
        assertTrue(vault.confirmed(txId, owner1));
    }

    function test_ConfirmTransaction() public {
        vm.prank(owner1);
        uint256 txId = vault.submitTransaction(user1, 0, "");

        vm.prank(owner2);
        vault.confirmTransaction(txId);

        ( , , , , uint256 confirmations, , ) = vault.transactions(txId);
        assertEq(confirmations, 2);
        assertTrue(vault.confirmed(txId, owner2));
    }

    function test_ExecuteTransaction() public {
        uint256 amountToSend = 1 ether;
        uint256 userBalanceBefore = user1.balance;
        uint256 vaultBalanceBefore = address(vault).balance;

        vm.prank(owner1);
        uint256 txId = vault.submitTransaction(user1, amountToSend, "");

        vm.prank(owner2);
        vault.confirmTransaction(txId);

        vm.warp(block.timestamp + vault.TIMELOCK_DURATION() + 1);

        vault.executeTransaction(txId);

        (,,, bool executed,,,) = vault.transactions(txId);
        assertTrue(executed, "Transaction should be executed");
        assertEq(user1.balance, userBalanceBefore + amountToSend, "User balance should be increased");
        assertEq(address(vault).balance, vaultBalanceBefore - amountToSend, "Vault balance should decrease");
    }
}
