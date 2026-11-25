// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {AgentPayVault} from "../contracts/AgentPayVault.sol";
import {IERC20} from "../contracts/IERC20.sol";
import {MockERC20} from "../test/MockERC20.sol";

/// @title DemoReverts — the two failure proofs of the AgentPay demo
/// @notice Simulation-only (run WITHOUT --broadcast): deploys a fresh
///         MockERC20 + vault on the local chain, funds it, opens a session,
///         then proves, with real on-chain reverts, that:
///           1. a payment above the per-payment cap reverts with
///              PerPaymentCapExceeded();
///           2. a payment after the owner revokes the session reverts with
///              SessionNotActive().
///         The reverts are caught with try/catch and their 4-byte selectors
///         are compared against the expected error selectors, so the log
///         lines below are verified facts, not assertions.
/// @dev    Run: forge script demo/DemoReverts.s.sol --rpc-url <anvil>
contract DemoReverts is Script {
    function run() external {
        address owner = vm.addr(uint256(keccak256("AgentPay demo owner")));
        address agent = vm.addr(uint256(keccak256("AgentPay demo agent")));
        address merchant = vm.addr(uint256(keccak256("AgentPay demo merchant")));

        MockERC20 token = new MockERC20("tUSD8", "tUSD8", 6);
        token.mint(owner, 1_000_000); // 1.00 tUSD8

        AgentPayVault vault = new AgentPayVault(IERC20(address(token)), owner);
        vm.prank(owner);
        token.approve(address(vault), 1_000_000);
        vm.prank(owner);
        vault.fund(1_000_000);
        vm.prank(owner);
        vault.createSession(agent, 400_000, 800_000, uint64(block.timestamp + 1 days));
        console.log("vault funded 1.00 tUSD8; session open (cap 0.40 / budget 0.80)");

        // 1. Over-cap payment must revert with PerPaymentCapExceeded().
        vm.prank(agent);
        try vault.pay(merchant, 400_001) {
            console.log("FAIL: over-cap payment did not revert");
        } catch (bytes memory reason) {
            bytes4 sel = bytes4(reason);
            bytes4 want = bytes4(keccak256("PerPaymentCapExceeded()"));
            console.log("over-cap pay 0.400001 reverted:", sel == want ? "PerPaymentCapExceeded" : "UNEXPECTED ERROR");
        }

        // In-limit payment succeeds.
        vm.prank(agent);
        vault.pay(merchant, 300_000);
        console.log("agent paid merchant 0.30 tUSD8 (within cap)");

        // 2. Owner revokes; any further payment must revert SessionNotActive.
        vm.prank(owner);
        vault.revokeSession(agent);
        console.log("owner revoked the session");
        vm.prank(agent);
        try vault.pay(merchant, 300_000) {
            console.log("FAIL: post-revoke payment did not revert");
        } catch (bytes memory reason) {
            bytes4 sel = bytes4(reason);
            bytes4 want = bytes4(keccak256("SessionNotActive()"));
            console.log("post-revoke pay reverted:", sel == want ? "SessionNotActive" : "UNEXPECTED ERROR");
        }

        uint256 remaining = vault.vaultBalance();
        vm.prank(owner);
        vault.withdraw(owner, remaining);
        console.log("owner recovered unspent 0.70 tUSD8; vault balance now 0");
    }
}
