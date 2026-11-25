# AgentPay — demo video narration script

Video: `demo/aevum-agentpay-demo.mp4` — 1280×720, H.264 + AAC, **2:02** (122 s),
2.4 MB. English voiceover, one idea per shot. Timestamps are the spoken
audio track; each shot's visuals start at the same time as its narration
(the 0.6 s pause between lines is the shot change).

## 0:00–0:07 — Title

> "AgentPay — a payment vault with training wheels for AI agents. Built for
> the Aevum Builder Challenge on the QDay testnet."

Visual: title card. AgentPay, tagline, "Aevum Builder Challenge #1 · QDay
testnet · chain 44005".

## 0:07–0:30 — The problem

> "AI agents are starting to spend money for us — paying per API call, per
> task, per dataset. But a normal wallet hands an agent everything, forever,
> with no undo. AgentPay fixes that. The owner funds a vault and gives the
> agent a session key with hard, on-chain limits: a cap per payment, a total
> budget, an expiry date, and instant revoke."

Visual: "The problem" slide; the four controls appear one by one —
per-payment cap, total budget cap, expiry, instant revoke.

## 0:30–0:46 — Live on Aevum testnet

> "The vault is live on Aevum testnet, chain 44005, holding tUSD8. Here it is
> on the block explorer — and a live read confirms the owner, the token, and
> a zero balance, because every cent was accounted for after the demo."

Visual: vault `0xa955AbFF336C03E4896294261EEDc0D753657B33`,
explorer-test.qday.info, then live `cast` reads (chain 44005, token tUSD8
`0x4565…3483`, owner `0x6347…02ed`, `vaultBalance()` = 0). Deployed 22 Nov
2026; 7 on-chain transactions: deploy · approve · fund · createSession ·
pay · revoke · withdraw. Tx hashes in `broadcast/Scenario.s.sol/44005/`.

## 0:46–0:58 — Tests

> "Before any demo, the rules are proven in code. Twenty-six Foundry tests
> cover every limit — caps, budget, expiry, revocation, and access control.
> All twenty-six pass."

Visual: real `forge test` output (10 representative lines + "Suite result:
ok. 26 passed; 0 failed; 0 skipped").

## 0:58–1:30 — The full flow (local chain)

> "Now the full flow, on a local chain. The owner funds the vault with one
> tUSD8, and opens a session for the agent: at most 0.40 per payment, 0.80
> in total, expiring in one day. The agent pays the merchant 0.30 — inside
> its limits. Then the owner revokes the session instantly, and withdraws the
> unspent 0.70. Final balances: the merchant has 0.30, the owner has 0.70
> back, and the vault holds zero."

Visual: real output of `forge script script/Scenario.s.sol --rpc-url <anvil>
--broadcast` (run 25 Nov 2026 on Anvil; token is a local MockERC20 with the
same 6 decimals as live tUSD8). Lines appear as the narration reaches them:
fund 1.00 → session created → agent pays 0.30 → revoke → recover 0.70 →
summary (spent 0.30, merchant 0.30, vault 0).

## 1:30–1:49 — The limits are real

> "And the limits are real. A payment of 0.400001 — one unit over the cap —
> reverts with PerPaymentCapExceeded. And after revocation, any payment
> reverts with SessionNotActive. The agent key can do exactly one thing,
> inside its limits — nothing else."

Visual: real output of `forge script demo/DemoReverts.s.sol` (simulation,
no broadcast). Both reverts are caught with try/catch and their 4-byte error
selectors are compared against the expected selectors in-script, so the
"reverted: …" lines are verified, not asserted.

## 1:49–1:59 — Closing

> "AgentPay gives AI agents spending power with limits — not full wallet
> keys. The code, the tests, and the live deployment are on GitHub. Link in
> the description."

Visual: closing card — github.com/masboyalexandria/aevum-agentpay, vault
address. The video holds on this card until 2:02.

---

## Sources for every shot

| Shot | Source (all in this repo unless noted) |
| --- | --- |
| Live vault reads | `cast` vs https://rpc-test.qday.info, 25 Nov 2026 (chain 44005, token tUSD8, owner, balance 0) |
| Testnet txs | `broadcast/Scenario.s.sol/44005/run-latest.json` (deploy 0x30293f… → withdraw 0x29403e…) |
| Test suite | `forge test` → `demo/forge-test.out` (26/26) |
| Full flow | `forge script script/Scenario.s.sol` on Anvil → `demo/scenario.out` |
| Reverts | `forge script demo/DemoReverts.s.sol` → `demo/reverts.out` |
| Narration audio | `demo/narration/s1.mp3` … `s7.mp3` (synthesized, voice avocado_v2:MAI_03) |
| Frame builder | `demo/build_frames.py` (PIL renders of the real outputs) |

## Honesty notes

- The on-chain flow is shown twice: once as the **live testnet deployment**
  (addresses + tx hashes + live reads) and once as a **fresh run on a local
  Anvil chain** (the scenario script re-executed 25 Nov 2026). The video
  labels the local run "local chain (Anvil)" on screen; it is never presented
  as testnet.
- No real funds anywhere: testnet tUSD8 / local MockERC20 only. No private
  key appears in the video, the narration, or any committed file — keys were
  passed via env vars only (Anvil's public test accounts for the local run).
- Expiry is covered by the test suite (`test_Pay_AtExactExpiry_Succeeds`,
  `test_Pay_RevertsAfterExpiry`) but is **not** shown as a separate video
  shot — the session's 1-day expiry is visible in the scenario parameters.
