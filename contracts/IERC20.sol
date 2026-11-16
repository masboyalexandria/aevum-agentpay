// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title IERC20 — minimal ERC-20 interface used by AgentPayVault
/// @notice Only the functions the vault needs. The vault talks to the token
///         through low-level calls (see `_safeTransfer` / `_safeTransferFrom`
///         in AgentPayVault) so that tokens which omit the boolean return
///         value are handled safely as well.
interface IERC20 {
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}
