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
