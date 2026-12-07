# AgentPay — DoraHacks Submission Package

**Challenge:** Aevum Builder Challenge #1 (QDay) — https://dorahacks.io/hackathon/qday/detail
**Submission deadline:** 11 Dec 2026, 16:00 HKT (08:00 UTC). Late submissions are not accepted.
**Judging:** 12–14 Dec 2026. **Demo Day (Top 5):** 15 Dec 2026, 14:00 HKT (06:00 UTC) — live 3–5 min video-call presentation.
**Prizes:** $1,500 USDT total — 1st $800, 2nd $500, 3rd $200.
**Team:** solo — masboyalexandria (registered solo on DoraHacks, 17 Nov 2026).

This file is the complete submission content. **Submitted 25 Nov 2026** —
DoraHacks Build https://dorahacks.io/build/51864, track Native AI
Assistants, status Under Review (see "Submission record" below).

## What the challenge requires (from the official DoraHacks page)

> "To successfully submit your project, teams must provide a comprehensive
> delivery package through the submission page."

1. **Technical deliverables**
   - Open-source codebase: a public GitHub repository link with clean, readable code.
   - Aevum blockchain integration: evidence the app uses QDay infrastructure
     (smart contracts, ERC-8004, QDay dapps).
   - Live deployment: a functional demo, prototype interface, or access to the
     packaged Docker image executing the application logic.
2. **Documentation & presentation**
   - Video pitch & demo: Top 5 projects are invited to a **3–5 minute video
     call presentation** demonstrating the live, operational workflow.
     (Note: the rules do **not** require a pre-recorded video link in the
     submission package itself — the video is a live call for finalists. The
     2:02 demo video below is supplied anyway as an extra asset, because the
     DoraHacks BUIDL form has a video-URL field.)
   - Project documentation: a brief overview explaining the problem, system
     architecture, core workflows, and technologies used.
3. **No malicious code**, no attempts to attack the platform or other participants.

Starter-kit "Before you submit" checklist (all satisfied unless noted):
- Submitted before the deadline. Submit early; the portal gets slow at the end.
- Repo is public and opens in a logged-out browser. ✅
- No private keys, `.env` files or API keys in the repo or its commit history. ✅
- A stranger can run the project from the README. ✅ (`forge test`, Docker)
- Contracts and payments are on Aevum testnet, not another network. ✅ (chain 44005)
- The demo link works without logging in. ✅ https://www.youtube.com/watch?v=urdOAv3UoCY (unlisted, 25 Nov 2026)
- Every team member is listed and registered. ✅ (solo)
- The repo has an open-source license (MIT), and reused templates are credited. ✅

## Ready-to-paste fields

### Project title

```
AgentPay
```

### Tagline (one line)

```
A payment vault with training wheels for AI agents — capped session keys, instant revoke, on Aevum testnet.
```

### Track

```
Native AI Assistants
```

(Fallback if the form does not list it: **Other business payment tools**.
AgentPay is an agentic-payment primitive: a human funds a vault and an AI
agent spends from it only through a session key with hard on-chain limits.
It does not fit Invoice Payments, Payroll/Vesting, Crowdfunding,
Confirmation of Payee, Decentralized Payments, or Digital Ownership.)

### Full description (paste into the BUIDL description field)

```
AgentPay — a payment vault with training wheels for AI agents.

THE PROBLEM
AI agents are starting to spend money on our behalf: paying per API call,
per task, per dataset. Handing an agent a normal wallet is handing it ALL
the money, forever, with no undo. If the key leaks or the agent misbehaves,
the loss is unbounded.

THE SOLUTION
A human funds a vault with tUSD8 and issues the agent a session key that
can spend only within hard, on-chain-enforced limits:
- Per-payment cap: no single payment may exceed this amount.
- Total budget cap: the key can never spend more than this, cumulatively.
- Expiry: the key stops working automatically at a set time.
- Instant revoke: the owner kills the key in one transaction, any time.
The agent's key can do exactly one thing — call pay. It cannot withdraw
the vault balance, raise its own limits, or extend its own lifetime.
Every payment emits an on-chain event: a complete, verifiable audit trail.

WHAT WAS BUILT (all on Aevum testnet, chain 44005, test tokens only)
- AgentPayVault.sol: funding, session creation/revocation, capped payments,
  owner withdrawals. Checks-effects-interactions; safe ERC-20 wrapper
  (handles tokens without a boolean return).
- 26 Foundry tests, all passing, covering every policy rule: per-payment
  cap, budget cap (including exact-boundary spends), expiry (including
  payment at the exact expiry second), revocation, unauthorized payers
  (including the owner, who is NOT implicitly an agent), under-funded
  vaults, owner-only operations.
- Live deployment + full scenario run on testnet, 22 Nov 2026 (see "Live
  deployment" below): funded 1.00 tUSD8, agent paid a merchant 0.30 tUSD8
  inside its limits, owner revoked the session instantly and recovered the
  unspent 0.70 tUSD8. A post-revoke payment reverts (SessionNotActive);
  an over-cap payment reverts (PerPaymentCapExceeded).
- Demo video (2:02) walking the live deployment, the 26/26 test run, the
  full flow, and both revert proofs.

WHY IT MATTERS
The same pattern fits per-task gig payments, subscription drips, IoT /
machine payments, and any "agent with a company card" workflow. AgentPay
is the least-privilege primitive the Aevum agent economy needs: spending
power with limits, not full wallet keys.
```

### GitHub repository (public)

```
https://github.com/masboyalexandria/aevum-agentpay
```

Branch: `master`. License: MIT.

### Demo video

```
https://www.youtube.com/watch?v=urdOAv3UoCY (unlisted, uploaded 25 Nov 2026)
Local file: demo/aevum-agentpay-demo.mp4 (2:02, 1280x720 H.264 + AAC, 2.4 MB)
Narration script: demo/narration-script.md
```

The video shows: the problem + four controls (0:00–0:30); the live vault on
the Aevum explorer with live `cast` reads (0:30–0:46); the 26/26 `forge
test` run (0:46–0:58); the full flow fund → pay → revoke → recover on a
local chain, labelled on screen as Anvil, never presented as testnet
(0:58–1:30); both revert proofs — `PerPaymentCapExceeded` and
`SessionNotActive` (1:30–1:49). No private key appears anywhere in the video.

### Live deployment (Aevum testnet, chain 44005)

| Item | Address / link |
| --- | --- |
| Vault — AgentPayVault | `0xa955AbFF336C03E4896294261EEDc0D753657B33` — https://explorer-test.qday.info/address/0xa955AbFF336C03E4896294261EEDc0D753657B33 |
| Token — tUSD8 (6 dp) | `0x456569838f1d43009A91ebA4263147Afd7233483` — https://explorer-test.qday.info/address/0x456569838f1d43009A91ebA4263147Afd7233483 |
| Owner / deployer | `0x6347d4675916B024e70E539091192249DA8F02ed` |
| Agent session key | `0xC33c6972C93B1c8136cfBE8fC312EaD1dd61e3fC` |
| Merchant (demo) | `0x8E5F656F1EFE21d52E38a910200b50EB9c61cAEa` |
| Network | Aevum testnet, chain ID 44005, RPC https://rpc-test.qday.info |
| Deploy commit | `9cfc3f6e2cf3359c6e64a157f8447472273cba81` (latest commit at deploy time, 22 Nov 2026; contract source unchanged since) |

Note: explorer source verification is not working yet (per the official
starter kit), so addresses + the exact deploy commit are shared instead.

**On-chain scenario transactions (all 22 Nov 2026, chain 44005):**

| Step | Tx hash | Explorer |
| --- | --- | --- |
| Deploy vault | `0x30293fc92101e82e3c7aa77d90daffd5358790a9d5350e2e3ac451d41f316e9b` | https://explorer-test.qday.info/tx/0x30293fc92101e82e3c7aa77d90daffd5358790a9d5350e2e3ac451d41f316e9b |
| Approve tUSD8 | `0x7effd1c5bcc3b8b329404529a8b85814c0d34a6da095d50b3380247c4aad36ce` | https://explorer-test.qday.info/tx/0x7effd1c5bcc3b8b329404529a8b85814c0d34a6da095d50b3380247c4aad36ce |
| Fund 1.00 tUSD8 | `0x2176e8267f70ca1e428497913e49361ebce1d7384def0b84a9f554679fb89c32` | https://explorer-test.qday.info/tx/0x2176e8267f70ca1e428497913e49361ebce1d7384def0b84a9f554679fb89c32 |
| Create session (cap 0.40 / budget 0.80 / 1-day expiry) | `0x8a06c58f433305c993c6c914ffe991e3e87b778e58424c15c7c8a3d8fbbf306a` | https://explorer-test.qday.info/tx/0x8a06c58f433305c993c6c914ffe991e3e87b778e58424c15c7c8a3d8fbbf306a |
| Agent pays merchant 0.30 tUSD8 | `0xb47dd131d11de34133562096ed0c1a183639dc1ab971b267f1a749616e967a05` | https://explorer-test.qday.info/tx/0xb47dd131d11de34133562096ed0c1a183639dc1ab971b267f1a749616e967a05 |
| Revoke session | `0x1eec803507890f08174bbbdcd4d7de33677d4bb556908ffb5a4d2e3548fbfeaa` | https://explorer-test.qday.info/tx/0x1eec803507890f08174bbbdcd4d7de33677d4bb556908ffb5a4d2e3548fbfeaa |
| Owner recovers 0.70 tUSD8 | `0x29403e05d54b353c8ff79ef68b28d9589a375df3c4530f7cbdfca28e975b6c6d` | https://explorer-test.qday.info/tx/0x29403e05d54b353c8ff79ef68b28d9589a375df3c4530f7cbdfca28e975b6c6d |

Final on-chain balances verified: merchant 0.30 tUSD8, owner 0.70 tUSD8
recovered, vault 0. Full record: `DEPLOYMENT.md`. (Raw broadcast file
`broadcast/Scenario.s.sol/44005/run-latest.json` is gitignored by design —
the hashes above are the public record.)

**Live failure proof (read-only, after revocation):**
`cast call pay(merchant, 300000)` from the agent key reverts:
`SessionNotActive`. Over-cap failure (`PerPaymentCapExceeded`) is covered
by the unit suite (26/26).

### Live demo / Docker image

No hosted web UI exists — AgentPay is a smart contract + scripts, not a
web app. The rules accept "a packaged Docker image executing the
application logic": the repo ships a `Dockerfile`; `docker build -t
agentpay . && docker run --rm agentpay` runs the full 26-test suite.
The runnable demo is the Foundry scenario script:

```bash
forge script script/Scenario.s.sol --rpc-url aevum_testnet --broadcast
```

(needs a faucet-funded testnet key; see `docs/aevum-testnet.md`).
Reproduction from a clean checkout is documented in the README.

### Documentation (in-repo)

- `README.md` — problem, architecture, scenario, tech stack, run instructions.
- `DEPLOYMENT.md` — live deployment record (addresses, scenario, balances).
- `docs/aevum-testnet.md` — verified network parameters (chain ID, RPC,
  explorer, faucet rules, tUSD8 address) with sources.
- `demo/narration-script.md` — demo video narration + sources for every shot.
- `demo/DemoReverts.s.sol` — the revert-proof script shown in the video.

### Technologies used

```
Solidity (Shanghai EVM) · Foundry (forge/cast) · tUSD8 (ERC-20, 6 dp) ·
Aevum testnet (QDay, chain 44005) · Docker
```

### Test results

```
forge test — 26/26 passed, 0 failed, 0 skipped.
Covers: per-payment cap, budget cap (incl. exact-boundary spends), expiry
(incl. payment at the exact expiry second), revocation, unauthorized
payers, under-funded vaults, owner-only operations.
```

### Prize-use plan (summary)

If AgentPay places, the prize funds the path from testnet demo to a
mainnet-ready product at QDay's mainnet launch: a security review of the
vault, a simple owner dashboard (fund / create session / revoke with live
spend charts), and an open-source session-key SDK so other Aevum builders
can add capped agent payments to their own apps.

## Submission record

Submitted 25 Nov 2026 — DoraHacks Build https://dorahacks.io/build/51864
(track Native AI Assistants, status Under Review). The steps below are the
record of how the submission was completed.

1. **Upload the demo video first:** ✅ DONE 25 Nov 2026 — `demo/aevum-agentpay-demo.mp4`
   uploaded to YouTube as **unlisted** (account: masboyalexandria):
   https://www.youtube.com/watch?v=urdOAv3UoCY — already in the
   "Demo video" field above.
2. Log in to DoraHacks as **masboyalexandria** (already registered solo for
   this challenge, 17 Nov 2026).
3. Open https://dorahacks.io/hackathon/qday/detail → **Submit BUIDL** (the
   exact form fields are only visible after login; the fields in this file
   cover everything the public rules ask for — if the form asks for anything
   extra, fill it from the README / DEPLOYMENT.md).
4. Paste: title, tagline, description, track (**Native AI Assistants**),
   GitHub repo URL, demo video URL, and the live-deployment links.
5. Submit **before 11 Dec 2026 08:00 UTC** (internal target: 10 Dec, buffer day).
6. Verify the submission shows on the challenge's BUIDL list and record the
   submission URL here.

## If AgentPay reaches Top 5

Demo Day is 15 Dec 2026, 14:00 HKT — a live 3–5 minute video-call
presentation of the working flow. **Mas presents** (live call, his step);
Maya prepares the runbook. The demo video script (`demo/narration-script.md`)
is the outline for that call.

## Sources

- Challenge page (rules, timeline, prizes, submission requirements):
  https://dorahacks.io/hackathon/qday/detail (read 25 Nov 2026)
- Official starter kit (tracks, "Submitting your project", pre-submit
  checklist, explorer-verification note):
  https://aevum-starter-kit.vercel.app/docs (read 25 Nov 2026)

## Fresh evidence added 8 Dec 2026 (for BUIDL update before 11 Dec 08:00 UTC)

Full scenario re-run on the live vault + both failure proofs live — tx hashes and
final balances in DEPLOYMENT.md ("Fresh verification run — 8 Dec 2026").
Unit suite re-run 8 Dec 2026: 26/26 passed. Paste-ready BUIDL update text:
`~/workspace/sweep-8des-penjuru/dorahacks-encode/aevum-qday/BUIDL-UPDATE.md`.
