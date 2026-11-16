// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {AgentPayVault} from "../contracts/AgentPayVault.sol";
import {IERC20} from "../contracts/IERC20.sol";

/// @dev The project's IERC20 interface intentionally omits `approve` (the vault
///      never approves); the scenario needs it to fund the vault, so it is
///      declared here, script-local.
interface IERC20Approve {
    function approve(address spender, uint256 amount) external returns (bool);
}

/// @title Scenario — the full AgentPay demo flow, end to end on Aevum testnet
/// @notice Walks the exact story the hackathon demo tells, in transactions
///         that all succeed on-chain:
///
///           1. the owner deploys the vault (or reuses $VAULT) and funds it;
///           2. the owner creates a capped, budgeted, expiring session for
///              the agent's key;
///           3. the agent pays a merchant within its limits;
///           4. the owner revokes the session, effective immediately;
///           5. the owner withdraws whatever the agent did not spend.
///
///         The two failure cases of the story — an over-cap payment and a
///         payment after revocation — are deliberately NOT part of this
///         broadcast script: forge refuses to broadcast a sequence that
///         contains a reverting call, even inside try/catch (verified in the
///         milestone-2 anvil dry-run). They are proven two other ways:
///
///           a. the unit suite (test/AgentPayVault.t.sol) covers both reverts
///              (PerPaymentCapExceeded, SessionNotActive) plus budget, expiry
///              and access-control failures — 26 tests;
///           b. live against the deployed vault, read-only, costing no gas:
///
///              # over-cap attempt (while the session is still active):
///              cast call $VAULT 'pay(address,uint256)' $MERCHANT 400001 \
///                --from $AGENT --rpc-url aevum_testnet
///              #   → Error: execution reverted: PerPaymentCapExceeded()
///
///              # post-revoke attempt (after this script has run):
///              cast call $VAULT 'pay(address,uint256)' $MERCHANT 300000 \
///                --from $AGENT --rpc-url aevum_testnet
///              #   → Error: execution reverted: SessionNotActive()
///
/// @dev    Required env:
///           DEPLOYER_PRIVATE_KEY  owner key (funds the vault, manages sessions)
///           AGENT_PRIVATE_KEY     agent session key (can only call `pay`)
///         Optional env:
///           TUSD8           token address (default: tUSD8 on Aevum testnet)
///           VAULT           existing vault to reuse instead of deploying
///           FUND_AMOUNT     atomic units, default 1_000000   (1.00 tUSD8)
///           PER_PAYMENT_CAP atomic units, default   400000   (0.40 tUSD8)
///           BUDGET_CAP      atomic units, default   800000   (0.80 tUSD8)
///           PAY_AMOUNT      atomic units, default   300000   (0.30 tUSD8)
///           SESSION_TTL     seconds,      default 1 days
///
///         Usage (once both wallets hold tQDAY for gas and the owner holds
///         at least FUND_AMOUNT of tUSD8):
///
///         DEPLOYER_PRIVATE_KEY=$OWNER_KEY AGENT_PRIVATE_KEY=$AGENT_KEY \
///         forge script script/Scenario.s.sol \
///           --rpc-url aevum_testnet --broadcast
contract Scenario is Script {
    /// @dev tUSD8 on Aevum testnet (chain ID 44005) — see docs/aevum-testnet.md.
    address internal constant TUSD8 = 0x456569838f1d43009A91ebA4263147Afd7233483;

    function run() external {
        uint256 ownerPk = vm.envUint("DEPLOYER_PRIVATE_KEY");
        uint256 agentPk = vm.envUint("AGENT_PRIVATE_KEY");
        address agent = vm.addr(agentPk);
        // The merchant is a passive recipient; derive its address from a
        // labelled pseudo-key so the demo is reproducible without a third
        // funded wallet. Nothing ever needs to sign as the merchant.
        address merchant = vm.addr(uint256(keccak256("AgentPay demo merchant")));
        address tokenAddr = vm.envOr("TUSD8", TUSD8);

        console.log("=== AgentPay scenario ===");
        console.log("owner:   ", vm.addr(ownerPk));
        console.log("agent:   ", agent);
        console.log("merchant:", merchant);
        console.log("token:   ", tokenAddr);

        AgentPayVault vault = _deployFundSession(ownerPk, tokenAddr, agent);
        _agentPay(agentPk, vault, merchant, _payAmount());
        _revoke(ownerPk, vault, agent);
        _withdrawRemainder(ownerPk, vault);
        _summarize(vault, tokenAddr, agent, merchant);
    }

    // -------------------------------------------------------------------------
    // Demo amounts (tUSD8 atomic units, 6 decimals), env-overridable
    // -------------------------------------------------------------------------

    function _fundAmount() internal view returns (uint256) {
        return vm.envOr("FUND_AMOUNT", uint256(1_000_000)); // 1.00 tUSD8
    }

    function _perPaymentCap() internal view returns (uint256) {
        return vm.envOr("PER_PAYMENT_CAP", uint256(400_000)); // 0.40 tUSD8
    }

    function _budgetCap() internal view returns (uint256) {
        return vm.envOr("BUDGET_CAP", uint256(800_000)); // 0.80 tUSD8
    }

    function _payAmount() internal view returns (uint256) {
        return vm.envOr("PAY_AMOUNT", uint256(300_000)); // 0.30 tUSD8
    }

    // -------------------------------------------------------------------------
    // Steps
    // -------------------------------------------------------------------------

    /// @dev Owner: deploy the vault if $VAULT is unset, fund it, open a session.
    function _deployFundSession(uint256 ownerPk, address tokenAddr, address agent)
        internal
        returns (AgentPayVault vault)
    {
        uint64 expiresAt = uint64(block.timestamp + vm.envOr("SESSION_TTL", uint256(1 days)));
        address vaultAddr = vm.envOr("VAULT", address(0));

        vm.startBroadcast(ownerPk);
        if (vaultAddr == address(0)) {
            vault = new AgentPayVault(IERC20(tokenAddr), vm.addr(ownerPk));
            console.log("vault deployed at:", address(vault));
        } else {
            vault = AgentPayVault(vaultAddr);
            console.log("reusing vault at: ", vaultAddr);
        }
        IERC20Approve(tokenAddr).approve(address(vault), _fundAmount());
        vault.fund(_fundAmount());
        vault.createSession(agent, _perPaymentCap(), _budgetCap(), expiresAt);
        vm.stopBroadcast();
        console.log("funded and session created (cap/budget/expiry enforced on-chain)");
    }

    /// @dev Agent: a payment inside the policy — the one thing a session key
    ///      is allowed to do.
    function _agentPay(uint256 agentPk, AgentPayVault vault, address merchant, uint256 amount) internal {
        vm.startBroadcast(agentPk);
        vault.pay(merchant, amount);
        vm.stopBroadcast();
        console.log("agent paid merchant:", amount);
    }

    /// @dev Owner: revoke the session, effective immediately.
    function _revoke(uint256 ownerPk, AgentPayVault vault, address agent) internal {
        vm.startBroadcast(ownerPk);
        vault.revokeSession(agent);
        vm.stopBroadcast();
        console.log("session revoked by owner");
    }

    /// @dev Owner: withdraw whatever the agent did not spend.
    function _withdrawRemainder(uint256 ownerPk, AgentPayVault vault) internal {
        uint256 remaining = vault.vaultBalance();
        vm.startBroadcast(ownerPk);
        vault.withdraw(vm.addr(ownerPk), remaining);
        vm.stopBroadcast();
        console.log("owner recovered unspent:", remaining);
    }

    function _summarize(AgentPayVault vault, address tokenAddr, address agent, address merchant) internal view {
        AgentPayVault.Session memory session = vault.getSession(agent);
        console.log("=== summary ===");
        console.log("vault:            ", address(vault));
        console.log("agent total spent:", session.spent);
        console.log("merchant received:", IERC20(tokenAddr).balanceOf(merchant));
        console.log("vault balance now:", vault.vaultBalance());
    }
}
