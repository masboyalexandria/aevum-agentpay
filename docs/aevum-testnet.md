# Aevum Testnet — Research Notes

Researched 2026-11-17 from official sources only (QDay Wiki, the PQA Labs
getting-started guide, the DoraHacks hackathon page, and the official
Blockscout explorer / public RPC, read directly on-chain).

## Network parameters

| Parameter | Value |
| --- | --- |
| Network name | QDay Aevum (Aevum Testnet) |
| Chain ID | **44005** (0xABE5) — verified live: `eth_chainId` on the RPC returned `0xabe5`, block height ≈ 3,335,379 at research time |
| Public RPC (HTTPS) | `https://rpc-test.qday.info` |
| Native currency | QDAY (testnet: tQDAY), 18 decimals |
| Block explorer | `https://explorer-test.qday.info` (Blockscout) |
| Contract verification | `forge verify-contract --chain-id 44005 --verifier blockscout --verifier-url https://explorer-test.qday.info/api` |
| Gas model | Ethereum EIP-1559 (base fee + priority fee) |

⚠️ Do not confuse the three QDay chain IDs: `44001` = QDay Origin mainnet,
`44003` = QDay Origin testnet, `44005` = Aevum Testnet. Addresses and balances
do **not** carry over between them.

## tUSD8 — the hackathon stablecoin

| Parameter | Value |
| --- | --- |
| Contract | `0x456569838f1d43009A91ebA4263147Afd7233483` |
| Name / symbol | tUSD8 / tUSD8 |
| Decimals | 6 |
| Total supply at research time | 3,227,400 tUSD8 (233 holders) |

Confirmed by reading the contract on-chain (`name()`, `symbol()`,
`decimals()`, `totalSupply()`) and via the official explorer's token index —
it is the only token named tUSD8 on Aevum Testnet. The wiki's User Guide also
refers to tUSD8 as the testnet stablecoin balance shown on the explorer.

> Note: the wiki's "Official contract addresses" reference page
> (community.qday.io) could not be fetched from this environment (HTTP 403).
> The address above was therefore confirmed on-chain instead; re-check it
> against the wiki contracts page once more at deployment time (milestone 2).

## Faucet (testnet QDAY for gas)

- Faucet contract: `0xE5074CBbd046AFb491EB8692abD6cF7ECCC6dEE5`
  (listed on the wiki's Official contract addresses page, per the PQA guide;
  contract code confirmed present on-chain).
- Two claim routes:
  1. **First claim:** `https://faucet.qday.info` — the site covers the gas for
     you, so a brand-new zero-balance wallet can claim.
  2. **Later claims:** the widget built into the wiki's "Get testnet tokens"
     page calls the faucet contract directly (needs a small tQDAY balance for
     gas).
- Rules: claims only from a regular wallet (EOA), not from a contract;
  per-address cooldown enforced on-chain.
- **Requirements verdict: no social-media tasks, no KYC, no account sign-up in
  the official documentation** — connect a wallet and claim. ✅ Faucet passes
  the hackathon's "testnet only, no real funds" constraint cleanly.
- Open item for milestone 2: the faucet dispenses tQDAY (gas). The documented
  route to tUSD8 is Q-Swap on the testnet (swap tQDAY → tUSD8) per the wiki
  User Guide's Earn section; confirm the exact flow when funding the demo
  wallet.

## Hackathon context (from the DoraHacks page)

- Aevum Builder Challenge #1: ship a practical stablecoin-payment application
  on Aevum Testnet using tUSD8 — one end-to-end flow with a smart contract, a
  simple interface or script, verified source code, and a short demo.
- Build window: 16 Nov – 11 Dec 2026, submissions close **11 Dec 2026 08:00
  UTC**. All code must be developed during the build window; testnet and test
  tokens only.
- Judging criteria explicitly reward: scoped session keys, spending limits,
  session expiration, instant revocation, on-chain audit trails, verified
  tx hashes / explorer links, clean tested code. AgentPay's design (capped,
  expiring, revocable agent session keys over a tUSD8 vault) is built directly
  on those criteria.
- Platform status note: per FAQ §5 (via the PQA guide), QDay's native
  ERC-4337 agent wallets / x402 tooling are still rolling out on testnet, so
  AgentPay implements the session-key policy at the application-contract
  layer using standard EVM tooling, which works today.

## Sources

- PQA Labs, "Aevum Testnet: How do I get started?" (official guide,
  2026-10-16): https://pqalabs.medium.com/aevum-testnet-how-do-i-get-started-qday-4dd0a6d64a34
- QDay Wiki — User Guide (explorer + tUSD8 references):
  https://wiki.qday.info/guide/handbook/user-guide/
- QDay Wiki — Why QDay (USD8 / agent infrastructure overview):
  https://wiki.qday.info/guide/handbook/why-qday/
- QDay official site (testnet quickstart, chain ID 44005): https://qday.io/
- DoraHacks — Aevum Builder Challenge #1:
  https://dorahacks.io/hackathon/qday/detail
- On-chain reads against https://rpc-test.qday.info and
  https://explorer-test.qday.info (2026-11-17).
