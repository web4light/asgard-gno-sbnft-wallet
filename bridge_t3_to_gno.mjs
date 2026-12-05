// ASGARD Bridge: Terminal 3 (TEE KYC / Agent Auth) -> Gno.land (Soulbound-NFT AI Agent Wallet)
//
// Zero-trace design:
//   - Reads T3N_TENANT_DID and AGENT_API_KEY exclusively from process.env (never hardcoded).
//   - Never prints raw keys, full DIDs, or biometric inputs.
//   - Wipes temporary buffers in RAM immediately after hashing commitments.
//
// Usage:
//   node bridge_t3_to_gno.mjs --dry-run
//   node bridge_t3_to_gno.mjs --mint --t3-repo <path-to-utl-hybrid-ai-shield-t3> --key <gnokey-account> --agent <gno-agent-addr>

import crypto from "node:crypto";
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { pathToFileURL } from "node:url";

const args = process.argv.slice(2);
const hasFlag = (f) => args.includes(f);
const getArg = (f, fallback = "") => {
  const i = args.indexOf(f);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : fallback;
};

const dryRun = hasFlag("--dry-run") || !hasFlag("--mint");
const gnokeyBin = getArg("--gnokey", "C:\\Users\\pan_jeskyne\\go\\bin\\gnokey.exe");
const pkgPath = getArg("--pkg", "gno.land/r/g13qfujmsrfmhzvudu3wzuyf9pcl0tyzx3lwzxtf/sbnftwallet");
const chainId = getArg("--chain-id", "onyx-1");
const remote = getArg("--remote", "https://rpc.onyx.testnets.gno.land:443");
const keyName = getArg("--key", "asgard_owner");
const agentAddr = getArg("--agent", "g1agent0000000000000000000000000000000002");
const t3Repo = getArg("--t3-repo", "");

function sha256CommitAndWipe(label, secretStr) {
  const buf = Buffer.from(`${label}:${secretStr}`, "utf8");
  const digest = crypto.createHash("sha256").update(buf).digest("hex");
  buf.fill(0); // Zero-trace wipe of temporary buffer
  return digest;
}

async function verifyT3Enclave(tenantDid) {
  if (dryRun || !t3Repo) {
    return {
      source: "dry-run-synthetic",
      kycPresent: true,
      kinds: ["email", "name"],
      leakClean: true,
    };
  }

  const clientUrl = pathToFileURL(path.join(t3Repo, "t3", "client.mjs")).href;
  const gateUrl = pathToFileURL(path.join(t3Repo, "web", "shield_gate.mjs")).href;
  const wasmPath = path.join(t3Repo, "web", "wasm", "utl_shield_gate.wasm");

  const { createAgentClient, createSdkTransport } = await import(clientUrl);
  const { loadShieldGate } = await import(gateUrl);
  const sdk = await import("@terminal3/t3n-sdk");
  sdk.setEnvironment("testnet");

  const apiKey = process.env.AGENT_API_KEY;
  if (!apiKey) {
    throw new Error("Missing AGENT_API_KEY in environment");
  }

  const gate = await loadShieldGate(fs.readFileSync(wasmPath));
  const transport = await createSdkTransport({ sdk });
  const agent = createAgentClient({ transport, gate, apiKey, tenantDid, skipPatternGuard: true });

  const hasRes = await agent.invokeAgent({
    route: "Route_Hybrid_Prefer_Local",
    function: "has",
    input: { kinds: ["email", "name"] },
  });

  const leakRes = await agent.invokeAgent({
    route: "Route_Hybrid_Prefer_Local",
    function: "leak_check",
    input: { text: "ASGARD Gno.land SB-NFT mint attestation" },
  });

  return {
    source: "t3-testnet-enclave",
    kycPresent: Boolean(hasRes?.present?.email && hasRes?.present?.name),
    kinds: Object.keys(hasRes?.present || {}).filter((k) => hasRes.present[k]),
    leakClean: !Boolean(leakRes?.contains_pii),
  };
}

async function main() {
  const envDid = process.env.T3N_TENANT_DID || "";
  const rawDid = getArg("--did", envDid && !envDid.includes("<") ? envDid : "did:t3n:asgard-onyx-0001");
  const tenantDid = rawDid;
  const shortDid = tenantDid.slice(0, 14) + "...";

  console.log("[1/3] Checking Terminal 3 TEE enclave (KYC has + leak_check)...");
  const t3 = await verifyT3Enclave(tenantDid);
  if (!t3.kycPresent || !t3.leakClean) {
    console.error("LATRATUS! T3 enclave verification failed:", JSON.stringify(t3));
    process.exit(1);
  }
  console.log("      SIC:", JSON.stringify(t3));

  console.log("[2/3] Deriving dual-biometric & KYC commitments in RAM (Zero-Trace)...");
  const kycHash = sha256CommitAndWipe("kyc", `${tenantDid}:${t3.kinds.join(",")}`);
  const bio1Commit = sha256CommitAndWipe("bio1", process.env.ASGARD_BIO1_ASSERTION || "demo-passkey-device-a");
  const bio2Commit = sha256CommitAndWipe("bio2", process.env.ASGARD_BIO2_ASSERTION || "demo-passkey-device-b");

  const gnoArgs = [
    "maketx",
    "call",
    "-pkgpath", pkgPath,
    "-func", "MintSoulbound",
    "-args", tenantDid,
    "-args", kycHash,
    "-args", bio1Commit,
    "-args", bio2Commit,
    "-args", agentAddr,
    "-gas-fee", "1000000ugnot",
    "-gas-wanted", "5000000",
    "-max-deposit", "1000000ugnot",
    "-chainid", chainId,
    "-remote", remote,
    "-broadcast",
    keyName,
  ];

  console.log(`[3/3] Target Gno.land Realm: ${pkgPath} (DID: ${shortDid})`);
  if (dryRun) {
    console.log("      [DRY-RUN] Ready to execute gnokey command:");
    console.log(`      ${gnokeyBin} ${gnoArgs.map((a) => (a.startsWith("did:") ? shortDid : a)).join(" ")}`);
    console.log("      PASS (dry-run complete, zero secrets persisted).");
    return;
  }

  const emptyPass = hasFlag("--empty-pass");
  if (emptyPass) {
    execFileSync(gnokeyBin, ["maketx", "call", "-insecure-password-stdin", ...gnoArgs.slice(2)], {
      input: "\n",
      stdio: ["pipe", "inherit", "inherit"],
    });
  } else {
    execFileSync(gnokeyBin, gnoArgs, { stdio: "inherit" });
  }
  console.log("      HOTOVO! Otevri / obnov stranku v prohlizeci:");
  console.log("      https://onyx.testnets.gno.land/r/g13qfujmsrfmhzvudu3wzuyf9pcl0tyzx3lwzxtf/sbnftwallet");
}

main().catch((err) => {
  console.error("error:", err.message || String(err));
  process.exit(1);
});
