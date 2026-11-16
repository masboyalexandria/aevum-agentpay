// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {AgentPayVault} from "../contracts/AgentPayVault.sol";
import {IERC20} from "../contracts/IERC20.sol";

/// @title Deploy — deploys AgentPayVault to Aevum testnet
/// @notice Usage (milestone 2, once the deployer wallet is faucet-funded):
///
///         TUSD8=0x456569838f1d43009A91ebA4263147Afd7233483 \
///         forge script script/Deploy.s.sol \
///           --rpc-url aevum_testnet \
///           --private-key $DEPLOYER_PRIVATE_KEY \
///           --broadcast
///
///         The deployer becomes the vault owner. Never use a key that holds
///         real funds — Aevum is a testnet and this key is for testnet only.
contract Deploy is Script {
    /// @dev tUSD8 on Aevum testnet (chain ID 44005) — see docs/aevum-testnet.md.
    address internal constant TUSD8 = 0x456569838f1d43009A91ebA4263147Afd7233483;

    function run() external returns (AgentPayVault vault) {
        address token = vm.envOr("TUSD8", TUSD8);
        address owner = vm.envOr("VAULT_OWNER", msg.sender);

        vm.startBroadcast();
        vault = new AgentPayVault(IERC20(token), owner);
        vm.stopBroadcast();
    }
}
