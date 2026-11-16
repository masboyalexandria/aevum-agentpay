// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {AgentPayVault} from "../contracts/AgentPayVault.sol";
import {IERC20} from "../contracts/IERC20.sol";
import {MockERC20} from "./MockERC20.sol";

/// @title AgentPayVault tests
/// @notice Covers the full session-key policy surface: funding, session
///         creation rules, per-payment cap, cumulative budget cap, expiry,
///         revocation, unauthorized payers, and owner withdrawals.
///         Amounts use 6 decimals, mirroring tUSD8 on Aevum testnet.
contract AgentPayVaultTest is Test {
    MockERC20 internal token;
    AgentPayVault internal vault;

    address internal owner = makeAddr("owner");
    address internal agent = makeAddr("agent");
    address internal recipient = makeAddr("recipient");
    address internal stranger = makeAddr("stranger");

    // Policy used by most tests: 25 tUSD8 per payment, 100 tUSD8 total budget.
    uint256 internal constant PER_PAYMENT_CAP = 25e6;
    uint256 internal constant BUDGET_CAP = 100e6;
    uint256 internal constant FUND_AMOUNT = 500e6;
    uint64 internal expiry;

    function setUp() public {
        token = new MockERC20("Test USD8", "tUSD8", 6);
        vault = new AgentPayVault(IERC20(address(token)), owner);
        expiry = uint64(block.timestamp + 1 days);

        // Owner starts funded and approves the vault to pull deposits.
        token.mint(owner, 10_000e6);
        vm.prank(owner);
        token.approve(address(vault), type(uint256).max);
    }

    // -- helpers ---------------------------------------------------------------

    function _fund(uint256 amount) internal {
        vm.prank(owner);
        vault.fund(amount);
    }

    function _createSession() internal {
        vm.prank(owner);
        vault.createSession(agent, PER_PAYMENT_CAP, BUDGET_CAP, expiry);
    }

    function _fundAndCreateSession() internal {
        _fund(FUND_AMOUNT);
        _createSession();
    }

    // -- funding ---------------------------------------------------------------

    function test_Fund_PullsTokensFromOwner() public {
        _fund(FUND_AMOUNT);
        assertEq(token.balanceOf(address(vault)), FUND_AMOUNT);
        assertEq(vault.vaultBalance(), FUND_AMOUNT);
    }

    function test_Fund_RevertsIfNotOwner() public {
        vm.prank(stranger);
        vm.expectRevert(AgentPayVault.NotOwner.selector);
        vault.fund(FUND_AMOUNT);
    }

    function test_Fund_RevertsOnZeroAmount() public {
        vm.prank(owner);
        vm.expectRevert(AgentPayVault.ZeroAmount.selector);
        vault.fund(0);
    }

    // -- session creation --------------------------------------------------------

    function test_CreateSession_StoresParameters() public {
        _createSession();
        AgentPayVault.Session memory s = vault.getSession(agent);
        assertEq(s.perPaymentCap, PER_PAYMENT_CAP);
        assertEq(s.budgetCap, BUDGET_CAP);
        assertEq(s.spent, 0);
        assertEq(s.expiresAt, expiry);
        assertTrue(s.active);
    }

    function test_CreateSession_RevertsIfNotOwner() public {
        vm.prank(stranger);
        vm.expectRevert(AgentPayVault.NotOwner.selector);
        vault.createSession(agent, PER_PAYMENT_CAP, BUDGET_CAP, expiry);
    }

    function test_CreateSession_RevertsOnZeroCap() public {
        vm.prank(owner);
        vm.expectRevert(AgentPayVault.InvalidCap.selector);
        vault.createSession(agent, 0, BUDGET_CAP, expiry);
    }

    function test_CreateSession_RevertsWhenPerPaymentCapExceedsBudget() public {
        vm.prank(owner);
        vm.expectRevert(AgentPayVault.InvalidCap.selector);
        vault.createSession(agent, BUDGET_CAP + 1, BUDGET_CAP, expiry);
    }

    function test_CreateSession_RevertsOnPastExpiry() public {
        vm.prank(owner);
        vm.expectRevert(AgentPayVault.InvalidExpiry.selector);
        vault.createSession(agent, PER_PAYMENT_CAP, BUDGET_CAP, uint64(block.timestamp));
    }

    function test_CreateSession_RevertsIfAlreadyActive() public {
        _createSession();
        vm.prank(owner);
        vm.expectRevert(AgentPayVault.SessionAlreadyActive.selector);
        vault.createSession(agent, PER_PAYMENT_CAP, BUDGET_CAP, expiry);
    }

    // -- payments ------------------------------------------------------------------

    function test_Pay_WithinLimits_Succeeds() public {
        _fundAndCreateSession();

        vm.prank(agent);
        vault.pay(recipient, 10e6);

        assertEq(token.balanceOf(recipient), 10e6);
        assertEq(token.balanceOf(address(vault)), FUND_AMOUNT - 10e6);
        assertEq(vault.getSession(agent).spent, 10e6);
    }

    function test_Pay_EmitsPaymentEvent() public {
        _fundAndCreateSession();

        vm.expectEmit(true, true, false, true, address(vault));
        emit AgentPayVault.Payment(agent, recipient, 10e6, 10e6);

        vm.prank(agent);
        vault.pay(recipient, 10e6);
    }

    function test_Pay_ExactCaps_Succeeds() public {
        _fundAndCreateSession();

        // Four payments of exactly the per-payment cap consume the budget exactly.
        for (uint256 i = 0; i < 4; i++) {
            vm.prank(agent);
            vault.pay(recipient, PER_PAYMENT_CAP);
        }
        assertEq(vault.getSession(agent).spent, BUDGET_CAP);
        assertEq(token.balanceOf(recipient), BUDGET_CAP);
    }

    function test_Pay_RevertsAbovePerPaymentCap() public {
        _fundAndCreateSession();

        vm.prank(agent);
        vm.expectRevert(AgentPayVault.PerPaymentCapExceeded.selector);
        vault.pay(recipient, PER_PAYMENT_CAP + 1);
    }

    function test_Pay_RevertsWhenBudgetWouldBeExceeded() public {
        _fundAndCreateSession();

        // Spend 90 of the 100 budget, then a further 25 must fail on budget
        // (it is within the per-payment cap, so the budget check is what bites).
        for (uint256 i = 0; i < 3; i++) {
            vm.prank(agent);
            vault.pay(recipient, PER_PAYMENT_CAP);
        }
        vm.prank(agent);
        vault.pay(recipient, 15e6);
        assertEq(vault.getSession(agent).spent, 90e6);

        vm.prank(agent);
        vm.expectRevert(AgentPayVault.BudgetCapExceeded.selector);
        vault.pay(recipient, PER_PAYMENT_CAP);
    }

    function test_Pay_RevertsAfterExpiry() public {
        _fundAndCreateSession();

        vm.warp(expiry + 1);
        vm.prank(agent);
        vm.expectRevert(AgentPayVault.SessionExpired.selector);
        vault.pay(recipient, 10e6);
    }

    function test_Pay_AtExactExpiry_Succeeds() public {
        _fundAndCreateSession();

        vm.warp(expiry);
        vm.prank(agent);
        vault.pay(recipient, 10e6);
        assertEq(token.balanceOf(recipient), 10e6);
    }

    function test_Pay_RevertsAfterRevoke() public {
        _fundAndCreateSession();

        vm.prank(owner);
        vault.revokeSession(agent);
        assertFalse(vault.getSession(agent).active);

        vm.prank(agent);
        vm.expectRevert(AgentPayVault.SessionNotActive.selector);
        vault.pay(recipient, 10e6);
    }

    function test_Pay_RevertsForAddressWithoutSession() public {
        _fundAndCreateSession();

        vm.prank(stranger);
        vm.expectRevert(AgentPayVault.SessionNotActive.selector);
        vault.pay(recipient, 10e6);
    }

    function test_Pay_RevertsForOwnerWithoutSession() public {
        _fundAndCreateSession();

        // The owner is not implicitly an agent: without a session, even the
        // owner cannot use `pay` (they use `withdraw` instead).
        vm.prank(owner);
        vm.expectRevert(AgentPayVault.SessionNotActive.selector);
        vault.pay(recipient, 10e6);
    }

    function test_Pay_RevertsWhenVaultUnderfunded() public {
        // Budget (100) exceeds the funded amount (50): a payment inside both
        // caps must still fail once it exceeds the actual vault balance.
        _fund(50e6);
        _createSession();

        vm.prank(agent);
        vault.pay(recipient, PER_PAYMENT_CAP);
        vm.prank(agent);
        vault.pay(recipient, PER_PAYMENT_CAP);

        vm.prank(agent);
        vm.expectRevert(AgentPayVault.InsufficientVaultBalance.selector);
        vault.pay(recipient, PER_PAYMENT_CAP);
    }

    function test_Pay_RevertsOnZeroAmount() public {
        _fundAndCreateSession();

        vm.prank(agent);
        vm.expectRevert(AgentPayVault.ZeroAmount.selector);
        vault.pay(recipient, 0);
    }

    // -- revocation / session lifecycle --------------------------------------------

    function test_Revoke_RevertsIfNotOwner() public {
        _createSession();

        vm.prank(stranger);
        vm.expectRevert(AgentPayVault.NotOwner.selector);
        vault.revokeSession(agent);
    }

    function test_CreateSession_AfterRevoke_StartsFresh() public {
        _fundAndCreateSession();

        vm.prank(agent);
        vault.pay(recipient, 10e6);

        vm.prank(owner);
        vault.revokeSession(agent);

        uint64 newExpiry = uint64(block.timestamp + 7 days);
        vm.prank(owner);
        vault.createSession(agent, PER_PAYMENT_CAP, BUDGET_CAP, newExpiry);

        AgentPayVault.Session memory s = vault.getSession(agent);
        assertTrue(s.active);
        assertEq(s.spent, 0);
        assertEq(s.expiresAt, newExpiry);
    }

    // -- withdrawals -----------------------------------------------------------------

    function test_Withdraw_ByOwner_Succeeds() public {
        _fund(FUND_AMOUNT);

        vm.prank(owner);
        vault.withdraw(owner, 200e6);

        assertEq(token.balanceOf(address(vault)), FUND_AMOUNT - 200e6);
        assertEq(token.balanceOf(owner), 10_000e6 - FUND_AMOUNT + 200e6);
    }

    function test_Withdraw_RevertsIfNotOwner() public {
        _fund(FUND_AMOUNT);

        vm.prank(stranger);
        vm.expectRevert(AgentPayVault.NotOwner.selector);
        vault.withdraw(stranger, 1e6);
    }

    function test_Withdraw_RevertsAboveBalance() public {
        _fund(FUND_AMOUNT);

        vm.prank(owner);
        vm.expectRevert(AgentPayVault.InsufficientVaultBalance.selector);
        vault.withdraw(owner, FUND_AMOUNT + 1);
    }
}
