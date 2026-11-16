// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "./IERC20.sol";

/// @title AgentPayVault — a capped, expiring, revocable payment vault for AI agents
/// @notice AgentPay lets a human (the vault owner) give an AI agent a *session key*
///         that can spend a stablecoin (tUSD8 on Aevum testnet) under strict,
///         on-chain-enforced limits:
///
///           1. a per-payment cap   — no single payment may exceed it;
///           2. a total budget cap  — cumulative spending may never exceed it;
///           3. an expiry timestamp — the key dies automatically at that time;
///           4. instant revocation  — the owner can kill the key in one transaction.
///
///         The agent's key can do exactly one thing: call `pay`. It cannot withdraw
///         the vault's funds, change its own limits, or extend its own lifetime.
///         Every payment emits an event, so the owner gets a complete on-chain
///         audit trail of what the agent spent, where, and when.
///
/// @dev    The vault is intentionally single-token and single-owner to keep the
///         trust surface small and the code easy to audit. Spending state is
///         updated before any external call (checks-effects-interactions).
contract AgentPayVault {
    // -------------------------------------------------------------------------
    // Types
    // -------------------------------------------------------------------------

    /// @notice A session key's spending policy and cumulative spend.
    struct Session {
        uint256 perPaymentCap; // max amount allowed for a single payment
        uint256 budgetCap; // max cumulative amount over the session's lifetime
        uint256 spent; // cumulative amount already paid out by this session
        uint64 expiresAt; // last timestamp at which the key may pay (unix seconds)
        bool active; // false once revoked (or before creation)
    }

    // -------------------------------------------------------------------------
    // State
    // -------------------------------------------------------------------------

    /// @notice The ERC-20 token this vault holds and pays out (tUSD8 on Aevum).
    IERC20 public immutable token;

    /// @notice The vault owner: funds the vault, manages sessions, can withdraw.
    address public owner;

    /// @notice Spending policy per session key (agent address).
    mapping(address agent => Session) private _sessions;

    // -------------------------------------------------------------------------
    // Events
    // -------------------------------------------------------------------------

    event Funded(address indexed from, uint256 amount);
    event SessionCreated(address indexed agent, uint256 perPaymentCap, uint256 budgetCap, uint64 expiresAt);
    event SessionRevoked(address indexed agent);
    event Payment(address indexed agent, address indexed to, uint256 amount, uint256 totalSpent);
    event Withdrawn(address indexed to, uint256 amount);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    // -------------------------------------------------------------------------
    // Errors
    // -------------------------------------------------------------------------

    error NotOwner();
    error ZeroAddress();
    error ZeroAmount();
    error InvalidCap();
    error InvalidExpiry();
    error SessionAlreadyActive();
    error SessionNotActive();
    error SessionExpired();
    error PerPaymentCapExceeded();
    error BudgetCapExceeded();
    error InsufficientVaultBalance();
    error TransferFailed();

    // -------------------------------------------------------------------------
    // Modifiers
    // -------------------------------------------------------------------------

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    // -------------------------------------------------------------------------
    // Constructor
    // -------------------------------------------------------------------------

    /// @param token_ The ERC-20 token the vault will hold (tUSD8 on Aevum testnet).
    /// @param owner_ The vault owner (the human delegating a budget to an agent).
    constructor(IERC20 token_, address owner_) {
        if (address(token_) == address(0) || owner_ == address(0)) revert ZeroAddress();
        token = token_;
        owner = owner_;
    }

    // -------------------------------------------------------------------------
    // Owner: funding and withdrawals
    // -------------------------------------------------------------------------

    /// @notice Fund the vault by pulling `amount` of the token from the owner.
    /// @dev The owner must have approved this contract for at least `amount`.
    function fund(uint256 amount) external onlyOwner {
        if (amount == 0) revert ZeroAmount();
        _safeTransferFrom(msg.sender, address(this), amount);
        emit Funded(msg.sender, amount);
    }

    /// @notice Withdraw `amount` of the token from the vault to `to`.
    /// @dev Withdrawing reduces the balance available to active sessions; it is
    ///      the owner's prerogative (sessions can only spend what is funded).
    function withdraw(address to, uint256 amount) external onlyOwner {
        if (to == address(0)) revert ZeroAddress();
        if (amount == 0) revert ZeroAmount();
        if (amount > token.balanceOf(address(this))) revert InsufficientVaultBalance();
        _safeTransfer(to, amount);
        emit Withdrawn(to, amount);
    }

    /// @notice Hand ownership of the vault to a new address.
    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    // -------------------------------------------------------------------------
    // Owner: session management
    // -------------------------------------------------------------------------

    /// @notice Create a session key for `agent` with the given spending policy.
    /// @param agent The agent's key address — the only address that may call `pay`.
    /// @param perPaymentCap Maximum amount for any single payment (token units).
    /// @param budgetCap Maximum cumulative spend for the whole session.
    /// @param expiresAt Last valid payment timestamp (unix seconds).
    /// @dev Reverts if the agent already has an active session: revoke it first.
    ///      This prevents silently resetting an agent's `spent` counter.
    function createSession(address agent, uint256 perPaymentCap, uint256 budgetCap, uint64 expiresAt)
        external
        onlyOwner
    {
        if (agent == address(0)) revert ZeroAddress();
        if (perPaymentCap == 0 || budgetCap == 0 || perPaymentCap > budgetCap) revert InvalidCap();
        if (expiresAt <= block.timestamp) revert InvalidExpiry();
        if (_sessions[agent].active) revert SessionAlreadyActive();

        _sessions[agent] = Session({
            perPaymentCap: perPaymentCap,
            budgetCap: budgetCap,
            spent: 0,
            expiresAt: expiresAt,
            active: true
        });

        emit SessionCreated(agent, perPaymentCap, budgetCap, expiresAt);
    }

    /// @notice Revoke an agent's session key, effective immediately.
    /// @dev The agent's recorded `spent` is kept for auditability; the key simply
    ///      cannot pay anymore. A fresh session can be created afterwards.
    function revokeSession(address agent) external onlyOwner {
        if (!_sessions[agent].active) revert SessionNotActive();
        _sessions[agent].active = false;
        emit SessionRevoked(agent);
    }

    // -------------------------------------------------------------------------
    // Agent: payments
    // -------------------------------------------------------------------------

    /// @notice Pay `amount` of the vault's token to `to`. Callable only by an
    ///         address holding an active, unexpired session (the agent's key).
    /// @dev Every policy check runs on every payment — there is no way for the
    ///      key to exceed its per-payment cap, its budget, or its lifetime.
    function pay(address to, uint256 amount) external {
        Session storage session = _sessions[msg.sender];

        // --- Checks ------------------------------------------------------------
        if (!session.active) revert SessionNotActive();
        if (block.timestamp > session.expiresAt) revert SessionExpired();
        if (to == address(0)) revert ZeroAddress();
        if (amount == 0) revert ZeroAmount();
        if (amount > session.perPaymentCap) revert PerPaymentCapExceeded();
        if (session.spent + amount > session.budgetCap) revert BudgetCapExceeded();
        if (amount > token.balanceOf(address(this))) revert InsufficientVaultBalance();

        // --- Effects (before any external call) --------------------------------
        session.spent += amount;

        // --- Interaction ---------------------------------------------------------
        _safeTransfer(to, amount);

        emit Payment(msg.sender, to, amount, session.spent);
    }

    // -------------------------------------------------------------------------
    // Views
    // -------------------------------------------------------------------------

    /// @notice The full spending policy and cumulative spend for `agent`.
    function getSession(address agent) external view returns (Session memory) {
        return _sessions[agent];
    }

    /// @notice The token balance currently held by the vault.
    function vaultBalance() external view returns (uint256) {
        return token.balanceOf(address(this));
    }

    // -------------------------------------------------------------------------
    // Internal: safe ERC-20 transfers
    // -------------------------------------------------------------------------

    /// @dev Transfer via low-level call; accepts tokens that return `true` and
    ///      tokens that return nothing (legacy style), rejects everything else.
    function _safeTransfer(address to, uint256 amount) internal {
        (bool ok, bytes memory data) =
            address(token).call(abi.encodeWithSelector(IERC20.transfer.selector, to, amount));
        if (!ok || (data.length != 0 && !abi.decode(data, (bool)))) revert TransferFailed();
    }

    /// @dev `transferFrom` counterpart of `_safeTransfer`.
    function _safeTransferFrom(address from, address to, uint256 amount) internal {
        (bool ok, bytes memory data) =
            address(token).call(abi.encodeWithSelector(IERC20.transferFrom.selector, from, to, amount));
        if (!ok || (data.length != 0 && !abi.decode(data, (bool)))) revert TransferFailed();
    }
}
