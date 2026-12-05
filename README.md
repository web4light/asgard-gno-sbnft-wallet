# ASGARD KYC / Soulbound-NFT AI Agent Wallet (Gno.land + Terminal 3)

> **No Ledger. No paper seed phrase.** Dual-Biometric 2-of-2 + Soulbound KYC Identity on Gno.land Onyx Testnet.

Built for the **Gnome Tavern Hackathon (Gno.land)** and integrated with **Terminal 3 (T3)** TEE privacy verification.

---

## Live Deployment on Gno.land Onyx Testnet (`onyx-1`)

- **Realm Path:** `gno.land/r/g13qfujmsrfmhzvudu3wzuyf9pcl0tyzx3lwzxtf/sbnftwallet`
- **Live gnoweb Dashboard:** https://onyx.testnets.gno.land/r/g13qfujmsrfmhzvudu3wzuyf9pcl0tyzx3lwzxtf/sbnftwallet
- **Owner Address:** `g13qfujmsrfmhzvudu3wzuyf9pcl0tyzx3lwzxtf`
- **First Soulbound KYC-NFT Mint TX (Block `1634483`):** `Xq3Vi+CzPQ2t6ZvsrIqf4Iee1iwMqxQx2KYf7ah7bAU=`

---

## Problem & Architecture

Hardware wallets force users to guard 24-word seed phrases on paper or steel plates. **ASGARD SB-NFT AI Agent Wallet** replaces paper seeds and raw key custody with a three-layer architecture:

1. **Soulbound KYC-NFT Realm (`sbnft_wallet.gno`):**
   - Strictly non-transferable on-chain identity (`Transfer` always panics with `LATRATUS!`).
   - Binds the user's Gno address to their **Terminal 3 DID** (`did:t3n:...`) and off-chain KYC commitment (`KycHash`).
   - Zero raw PII or biometrics ever touch the chain — only SHA-256 commitments.
2. **Dual-Biometric 2-of-2 Authorization (`AuthorizeAgentAction`):**
   - AI agent execution requires two distinct biometric commitments (`Bio1Commit != Bio2Commit`) plus a monotonic anti-replay `Nonce`.
   - Instant kill-switch (`FreezeAgent`) lets the owner revoke their AI agent in one call.
3. **Zero-Trace Off-Chain Bridge (`bridge_t3_to_gno.mjs`) & WebAuthn Demo (`index.html`):**
   - Calls Terminal 3 TEE enclave (`has` + `leak_check`) before minting.
   - Derives commitments in RAM and immediately wipes temporary buffers (`buf.fill(0)`).

---

## Quick Verification

### Run Ada/SPARK Formal Proofs (Overflow & Zero-Trace Guard)
```bash
cd spark
gnatprove -P sbnft_wallet_contracts.gpr
```
Verified with **GNATprove 16.1.0**:
```text
Success: all checks proved (20 checks).
```
Mathematically proves absence of integer/buffer overflow (`Nonce`, `Tx_Count`, `Zero_Trace_Arena`), Soulbound owner immutability, 2-of-2 biometric guard, and complete RAM wiping.

### Run Gno Unit Tests
```bash
gno test -v .
```
Expected output:
```text
=== RUN   TestMintAndDualBiometricAuthorize    --- PASS
=== RUN   TestFreezeAgentBlocksExecution       --- PASS
=== RUN   TestSoulboundCannotTransfer          --- PASS
```

### Run T3-to-Gno Bridge (Dry-Run)
```bash
node bridge_t3_to_gno.mjs --dry-run
```

### Open Dual-Biometric Web Demo
Open `index.html` locally in any modern browser (zero external scripts, zero cookies, RAM-only).

---

## License
GNU General Public License v3.0 ([LICENSE](LICENSE))
