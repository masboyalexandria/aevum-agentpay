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
> The address above was therefore confirmed on-chain instead.
>
> **Milestone-2 re-check (2026-11-17): CONFIRMED.** QDay's official links page
> (https://qday.io/official-links, "Last verified: 10 November 2026") lists
> tUSD8 on Aevum · 44005 as exactly `0x456569838f1d43009A91ebA4263147Afd7233483`.
> The milestone-1 address is correct.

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

## Milestone 2 (2026-11-17) — deployment prep findings

### Demo wallets (testnet only)

| Role | Address | Key location |
| --- | --- | --- |
| Owner / deployer | `0x6347d4675916B024e70E539091192249DA8F02ed` | `~/workspace/frantic-and-agents/aevum-testnet-key.txt` (chmod 600) |
| Agent (session key) | `0xC33c6972C93B1c8136cfBE8fC312EaD1dd61e3fC` | `~/workspace/frantic-and-agents/aevum-agent-key.txt` (chmod 600) |
| Merchant (demo recipient) | derived in-script from the label "AgentPay demo merchant" | no key needed — passive recipient |

Both wallets were created fresh for this testnet and hold nothing anywhere.
**Never** use them on mainnet or send them real funds.

### Faucet mechanics — final verdict (read from the site bundle + on-chain)

There are **two** tQDAY faucet contracts, and the wiki-listed one is not the
live one:

| Contract | State (2026-11-17) |
| --- | --- |
| `0xE5074CBbd046AFb491EB8692abD6cF7ECCC6dEE5` (wiki / official-links "QDayFaucet") | `paused() == true`, balance **0** — `claim()` reverts `Paused` from every sender. Cannot dispense. |
| `0x33d19Bde2e1798c13808f17BfBa1780b28e4bACC` (the address the live faucet site is configured with, per its page env and `GET https://faucet.qday.info/gasapi/info`) | `paused() == false`, balance ≈ **685 tQDAY**, `dripAmount()` = 5 tQDAY, `cooldown()` = 86400 s (24 h), `timeUntilNextClaim(our deployer) == 0` (eligible now) |

Shared interface (from the site bundle's embedded ABI):
`claim(address to)`, `dripAmount()`, `cooldown()`, `paused()`,
`timeUntilNextClaim(address)`.

**Claims are operator-relayed, not self-service.** On the live contract,
`claim(to)` reverts `NotOperator` for everyone except the site's backend
operator. The website flow is: connect wallet → click Claim → solve a
reCAPTCHA/Turnstile captcha → the frontend POSTs `{address, captchaToken}`
to `https://faucet.qday.info/gasapi/claim` → the operator calls `claim(to)`
and pays the gas (5 tQDAY lands in the connected wallet). Verified by probe:
the same POST without a captcha token returns HTTP 403
`"captcha verification failed"`. There is **no address-only or API route** —
the first claim is necessarily an interactive browser step (see the
milestone-2 report for the exact browser task).

The gas backend also runs a small "gas drip" sponsorship
(`gasDrip` = 0.0002 tQDAY for accounts under the 0.0001 tQDAY threshold that
already hold ≥ 0.0001 tQDAY or ≥ 1 tUSD8 — `GET /gasapi/eligibility`);
not needed for this project.

### Getting tUSD8 — the concrete routes

1. **Faucet site, tUSD8 tab (primary route).** A *separate* faucet contract,
   `0x4551B2a3dE4F43e6613E23edf798Ab4FB0211564`, holds ≈ 298,443 tUSD8 and
   drips **1 tUSD8 per claim, 24 h cooldown** (per the backend's `/info`:
   `dripAmount = 1000000`). It is likewise operator-gated (`claim()` reverts
   `NotOperator` from a plain wallet). The site flow is an **email-code
   sign-in** (no wallet connect): `POST /api/tusd8/request {email}` sends an
   8-character code, `POST /api/tusd8/verify {email, code}` opens a session,
   `POST /api/tusd8/status` then reports the account's **main wallet** as the
   recipient — the tUSD8 is paid to that portal main wallet, not to an
   arbitrary address. From there it can be transferred to the deployer wallet
   like any ERC-20 (needs a little tQDAY for gas in the sending wallet).
   One claim = 1 tUSD8, which exactly matches the scenario's default
   `FUND_AMOUNT` of 1.00 tUSD8.
2. **Q-Swap (the milestone-1 assumption) does not exist on this testnet.**
   Per the official wiki, Q-Swap runs on **QDay Origin mainnet (chain
   44001)** with QDAY/WABEL/USD8 pairs (portal.qday.io/en/qday-swap); no
   Q-Swap deployment or router is published for Aevum testnet (44005), and
   no swap can be executed from a zero balance anyway. Do not plan around it.

### Deploy + scenario readiness

- `script/Deploy.s.sol` — unchanged; deploys the vault.
- `script/Scenario.s.sol` — NEW: the full demo flow as one broadcast run
  (deploy → approve+fund → createSession → agent pay → revoke → withdraw),
  env-configurable amounts. Dry-run end-to-end against a local anvil chain
  with a 6-decimal mock token on 2026-11-17: all transactions succeeded,
  merchant received exactly the pay amount, owner recovered the unspent
  remainder, and a post-revoke `pay` reverts `SessionNotActive`. The
  over-cap/post-revoke failure cases are covered by the 26-test unit suite
  and by read-only `cast call` probes documented in the script header
  (forge will not broadcast sequences containing reverting calls).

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
