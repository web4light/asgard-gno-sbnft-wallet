# Gnome Tavern Hackathon (Gno.land) — Submission Text

## Project Name
**ASGARD KYC / Soulbound-NFT AI Agent Wallet**

## Tagline
No Ledger, no paper seed phrase — Dual-Biometric 2-of-2 + Terminal 3 DID + Soulbound KYC Identity for AI Agents on Gno.land.

## Live On-Chain Demo (Onyx Testnet `onyx-1`)
- **gnoweb Realm:** https://onyx.testnets.gno.land/r/g13qfujmsrfmhzvudu3wzuyf9pcl0tyzx3lwzxtf/sbnftwallet
- **Realm Path:** `gno.land/r/g13qfujmsrfmhzvudu3wzuyf9pcl0tyzx3lwzxtf/sbnftwallet`
- **Verified Mint Transaction (Block 1634483):** `Xq3Vi+CzPQ2t6ZvsrIqf4Iee1iwMqxQx2KYf7ah7bAU=`

## What It Does
Traditional crypto wallets force users to write 24-word seed phrases on paper or buy hardware dongles — and offer zero native guardrails for autonomous AI agents.

**ASGARD SB-NFT AI Agent Wallet** solves both on **Gno.land**:
1. **Soulbound KYC-NFT (`MintSoulbound`):** Mints a strictly non-transferable identity bound to the user's Gno address, their off-chain **Terminal 3 DID**, and a SHA-256 KYC attestation hash. Attempting `Transfer` always panics (`LATRATUS!`).
2. **Dual-Biometric 2-of-2 Guard (`AuthorizeAgentAction`):** AI agents can only execute actions when backed by two distinct biometric commitments (`Bio1Commit != Bio2Commit`) and a monotonic anti-replay `Nonce`.
3. **Instant Kill-Switch (`FreezeAgent`):** The human owner can freeze/unfreeze their AI agent in a single call.
4. **Zero-Trace Privacy:** No raw PII, biometrics, or seed phrases ever touch the blockchain or disk. Temporary buffers are wiped in RAM immediately after hashing (`bridge_t3_to_gno.mjs` and `index.html`).
5. **Native `gnoweb` Audit Trail (`Render`):** Every mint, agent execution, freeze, and failed authorization is transparently rendered as live Markdown directly from the Realm.

## Verification
- `gno test -v .` passes **3/3** unit tests (`TestMintAndDualBiometricAuthorize`, `TestFreezeAgentBlocksExecution`, `TestSoulboundCannotTransfer`).
- Deployed and verified live on **Gno.land Onyx Testnet (`onyx-1`)** with an active `MINT_SBNFT` audit record (`SIC`).
