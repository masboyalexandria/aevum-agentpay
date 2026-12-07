# AgentPay — Aevum Testnet Deployment Record

Deployed and exercised live on Aevum testnet (QDay, chain ID 44005) on 22 Nov 2026.

- Vault: 0xa955AbFF336C03E4896294261EEDc0D753657B33
- Owner/deployer: 0x6347d4675916B024e70E539091192249DA8F02ed
- Agent session key: 0xC33c6972C93B1c8136cfBE8fC312EaD1dd61e3fC
- Merchant (demo): 0x8E5F656F1EFE21d52E38a910200b50EB9c61cAEa
- Token: tUSD8 0x456569838f1d43009A91ebA4263147Afd7233483 (6 dp)

Scenario (script/Scenario.s.sol, broadcast, all successful):
- Funded 1.00 tUSD8; session created (per-payment cap 0.40, budget 0.80, 1-day expiry)
- Agent paid merchant 0.30 tUSD8
- Owner revoked the session; owner recovered the unspent 0.70 tUSD8
- Final on-chain balances verified: merchant 0.30 tUSD8, deployer 0.70 tUSD8, vault 0

Live failure proof (read-only, after revocation):
- cast call pay(merchant, 300000) from the agent -> execution reverted: SessionNotActive
- Over-cap failure (PerPaymentCapExceeded) is covered by the unit suite (26/26 tests).

Funding path: Mas bridged ETH Arbitrum->mainnet via Across (mainnet 0.0001889 ETH verified),
claimed 5 tQDAY + 1 tUSD8 from faucet.qday.info to his own address, then transferred
4.9 tQDAY + 1 tUSD8 to the deployer on Aevum testnet. Deployer sent 0.5 tQDAY to the agent
for gas (tx 0xda1aa2f3e2f670cb176e6c0a720ac608afb8a6983b5ffffe37d73ee994fbdf1c).
Scenario tx hashes are in broadcast/Scenario.s.sol/44005/run-latest.json.

## Fresh verification run — 8 Dec 2026 (pre-submission)

Re-ran the full scenario on the same live vault, plus both failure proofs live:

- Scenario (fund 0.50 tUSD8; session cap 0.20 / budget 0.40 / 1-day expiry; agent paid 0.15; revoke; owner recovered 0.35):
  - approve `0x18a391aa2fe9bca37e37fbd33e3e3cb0f1c9246e3bd28930a49f8f4e312cbc90`
  - fund `0xaa7c2f0b476cd3f4e2087f00b4a04e7d5ed8cd5bd608f7a190fbcd29ca104267`
  - createSession `0x55d49f099b0706c7a4b63315e17431c9b054c9f99de331a818e98fa3e8f72c5d`
  - pay `0xd8886bc1ac142d84f8505551dd1591c25776fb2e6641e4bc6fee6ff4098c363c`
  - revokeSession `0x3834e9d7b13064951b82645e449c56cde5844ec7b620d28d09410ff3a00776ea`
  - withdraw `0xacf9638b8468411dffe9522203b2a2429e01ef6fd2c6f3cd5fe920435beb43f7`
- Over-cap proof (session cap 0.05, attempted pay 0.06, read-only): reverted `PerPaymentCapExceeded` (0xbb539dcf). Session tx `0x2b7b8d48ba1f8b469a096413ca27ad6bf5944efd1da6481d5275a6fee962d24e`.
- Post-revoke proof (revoke tx `0x85af117fb39f7427b61e81431aef6f45f1e356514b9ba5f299eb3d107ef013b0`): attempted pay reverted `SessionNotActive` (0x27406db9).
- Final balances verified by direct RPC read: owner 0.55 tUSD8, merchant 0.45 tUSD8, vault 0.
- Unit suite re-run 8 Dec 2026: 26/26 passed.
