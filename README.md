# AgentPay — a payment vault with training wheels for AI agents

**Built for the Aevum Builder Challenge #1 (QDay) — Aevum testnet, chain ID 44005.**

AI agents are starting to spend money on our behalf: paying per API call, per
task, per dataset. Handing an agent a normal wallet is handing it *all* the
money, forever, with no undo. **AgentPay fixes that.** A human funds a vault
and issues the agent a *session key* that can spend only within hard,
on-chain-enforced limits:

| Control | Meaning |
| --- | --- |
| **Per-payment cap** | No single payment may exceed this amount. |
| **Total budget cap** | The key can never spend more than this, cumulatively. |
| **Expiry** | The key stops working automatically at a set time. |
| **Instant revoke** | The owner can kill the key in one transaction, any time. |

The agent's key can do exactly one thing — call `pay`. It cannot withdraw the
vault balance, raise its own limits, or extend its own lifetime. Every payment
emits an on-chain event, giving the owner a complete, verifiable audit trail.

## The payment scenario

> **An AI research agent pays per API call from a capped budget.**
>
> 1. The owner funds the vault with **500 tUSD8** and creates a session for
>    the agent's key: max **0.05 tUSD8 per call**, **10 tUSD8 total budget**,
>    expiring in **24 hours**.
> 2. The agent works autonomously: each time it calls a paid data API, it pays
>    the provider from the vault with `pay(provider, 0.05 tUSD8)`.
> 3. If the agent's key is leaked or the agent misbehaves, the worst case is
>    bounded: at most 10 tUSD8, in slices of 0.05, and only until the owner
>    revokes the session or it expires — never the owner's whole wallet.

The same pattern fits per-task gig payments, subscription drips, IoT/machine
payments, and any "agent with a company card" workflow.

## Architecture

```
                fund()                createSession()
  Owner (human) ──────►  ┌──────────────────────────────┐
                         │        AgentPayVault         │
                         │  holds tUSD8 (ERC-20)        │
                         │  sessions[agent] = {         │
                         │    perPaymentCap, budgetCap, │
                         │    spent, expiresAt, active }│
                         └──────────────┬───────────────┘
                revoke() ▲              │ pay(to, amount)
                         │              ▼   (agent key only,
                Owner ───┘         Recipient    caps enforced
                                    (API provider,  on every call)
                                     worker, merchant)
```

- **`contracts/AgentPayVault.sol`** — the whole protocol: funding, session
  creation/revocation, capped payments, owner withdrawals. Single-token,
  single-owner by design to keep the trust surface small and auditable.
  Spending state is updated before any external call
  (checks-effects-interactions), and token transfers use a safe low-level
  wrapper that also handles tokens without a boolean return value.
- **`contracts/IERC20.sol`** — the minimal token interface the vault needs.
- **`test/`** — a Foundry suite (26 tests) covering every policy rule:
  per-payment cap, budget cap (including exact-boundary spends), expiry
  (including payment at the exact expiry second), revocation, unauthorized
  payers (including the owner, who is *not* implicitly an agent),
  under-funded vaults, and owner-only operations. `MockERC20` mirrors
  tUSD8's 6 decimals.
- **`script/Deploy.s.sol`** — one-command deployment to Aevum testnet.
- **`docs/aevum-testnet.md`** — verified network parameters (chain ID, RPC,
  explorer, faucet rules, tUSD8 address) with sources.

## Aevum integration

- **Network:** Aevum testnet, chain ID **44005**, RPC
  `https://rpc-test.qday.info`, explorer `https://explorer-test.qday.info`.
- **Token:** tUSD8 — `0x456569838f1d43009A91ebA4263147Afd7233483` (6 decimals),
  the native testnet stablecoin the vault holds and pays out.
- **Deployment:** milestone 2 (see plan below) — the vault will be deployed
  and source-verified on the Blockscout explorer, and the demo will link the
  live transactions (fund → createSession → pay → revoke) as verifiable
  on-chain proof.

## Run it

Prerequisite: [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
# Run the full test suite (26 tests)
forge test

# Or, with Docker — no local toolchain needed
docker build -t agentpay .
docker run --rm agentpay
```

Deploy to Aevum testnet (needs a faucet-funded testnet key — see
`docs/aevum-testnet.md` for the faucet rules):

```bash
forge script script/Deploy.s.sol \
  --rpc-url aevum_testnet \
  --private-key $DEPLOYER_PRIVATE_KEY \
  --broadcast
```

## Milestone plan to submission (deadline 11 Dec 2026, 08:00 UTC)

- [x] **M1 — Foundation (17 Nov):** testnet research, vault contract,
      26-test suite, deploy script, Dockerfile, README.
- [ ] **M2 — Testnet deployment (by 24 Nov):** faucet-fund a dedicated
      testnet wallet, deploy + verify the vault on the explorer, obtain
      tUSD8 (Q-Swap), run the full scenario on-chain (fund → session →
      payments → revoke) and record the tx hashes.
- [ ] **M3 — Agent demo script (by 1 Dec):** a small off-chain agent runner
      that holds only the session key and pays per simulated API call,
      printing explorer links per payment; graceful handling of cap/budget/
      expiry rejections.
- [ ] **M4 — Docs & demo video (by 8 Dec):** architecture write-up,
      prize-use plan, 3–5 minute pitch + demo video walking the live flow.
- [ ] **M5 — Submission (by 10 Dec):** public GitHub repo, DoraHacks
      submission package, buffer day before the deadline.

## Prize-use plan (summary)

If AgentPay places, the prize funds the path from testnet demo to a
mainnet-ready product at QDay's mainnet launch: a security review of the
vault, a simple owner dashboard (fund / create session / revoke with live
spend charts), and an open-source session-key SDK so other Aevum builders
can add capped agent payments to their own apps. Full plan in the
submission documentation.

## License

MIT
