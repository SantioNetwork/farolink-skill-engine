---
name: FaroLink Cross-Chain Routing Skill
version: 1.0.0
description: >
  AI agent skill for cross-chain token routing, swaps, bridging, RWA compliance checking,
  and delivery tracking on Pharos Network using FaroLink infrastructure.
  Supports 22+ tokens across 7 chains with 7 bridge protocols.
author: Stephen Benti
contract: "0xD499C6681e5496e69434C97e9B52C61Da62d4Fd6"
network: Pharos Atlantic Testnet (688689)
---

# FaroLink Cross-Chain Routing Skill

> v1.0.0 · Pharos Atlantic Testnet & Pacific Mainnet

## What This Skill Does

FaroLink is the **cross-chain liquidity routing engine** for the Pharos ecosystem. This skill enables an AI agent to:

- **Find optimal swap routes** across 7 chains and 109 pool pairs using Dijkstra pathfinding
- **Execute on-chain swaps** via the deployed FaroLinkRouter contract
- **Bridge tokens cross-chain** through 7 bridge protocols (Pharos Native, deBridge, LayerZero, CCTP, CCIP, Axelar, Wormhole)
- **Check KYC/AML compliance** for wallets wanting to trade RWA tokens (USDM, USDY, S-UST, etc.)
- **Track delivery status** of cross-chain transfers
- **Query on-chain state** — balances, pool reserves, fee parameters, token info

## Prerequisites

### Required Tools

```bash
# 1. Foundry (cast + forge) — for on-chain operations
which cast || (curl -L https://foundry.paradigm.xyz | bash && source ~/.zshenv && foundryup)
cast --version
forge --version

# 2. curl — for FaroLink API calls (routing, compliance, tracking)
which curl

# 3. jq — for JSON response parsing
which jq || echo "Install jq: https://stedolan.github.io/jq/download/"
```

### Environment Configuration

```bash
# Private key for write operations
export PRIVATE_KEY=0xYOUR_PRIVATE_KEY_HERE

# Pharos Atlantic RPC
export RPC=https://testnet.dplabs-internal.com
# Alternative Pharos Atlantic RPCs (fallback)
# export RPC=https://atlantic.dplabs-internal.com

# Derive deployer address
export DEPLOYER=$(cast wallet address --private-key $PRIVATE_KEY)

# FaroLink API (public demo — no key required)
export FAROLINK_API=https://api.farolink.xyz

# FaroLink Router contract on Pharos Atlantic
export FAROLINK_ROUTER=0xD499C6681e5496e69434C97e9B52C61Da62d4Fd6
```

### Network Configuration

Network details are stored in `assets/networks.json`. The primary network is:

| Parameter      | Value                                       |
|----------------|---------------------------------------------|
| Network        | Pharos Atlantic Testnet                     |
| Chain ID       | 688689                                      |
| RPC URL        | `https://testnet.dplabs-internal.com`       |
| Explorer       | `https://atlantic.pharosscan.xyz`           |
| Native Token   | PHRS (18 decimals)                          |
| FaroLink API   | `https://api.farolink.xyz`                  |
| Router Address | `0xD499C6681e5496e69434C97e9B52C61Da62d4Fd6`|

## Capability Index

| User Need | Capability | Detailed Instructions |
|-----------|------------|----------------------|
| Find best route / get quote / cross-chain price / how much will I get | FaroLink RouteQuote — `curl` API + route analysis | → [references/route.md](references/route.md) |
| Compare routes / cheapest bridge / fastest path | FaroLink RouteQuote — multi-route comparison | → [references/route.md](references/route.md) |
| Swap tokens / exchange on Pharos / trade USDC for WPHRS | FaroLink ExecuteSwap — `cast send` to Router | → [references/swap.md](references/swap.md) |
| Swap native PHRS / trade PHRS for tokens | FaroLink ExecuteSwapNative — `cast send` payable | → [references/swap.md](references/swap.md#native-input-swap) |
| Bridge tokens / move assets cross-chain / transfer to Pharos | FaroLink CrossChainBridge — `curl` API + `cast send` | → [references/bridge.md](references/bridge.md) |
| Bridge USDC from Ethereum to Pharos | FaroLink CrossChainBridge with CCTP | → [references/bridge.md](references/bridge.md) |
| Bridge RWA tokens / move regulated assets | FaroLink CrossChainBridge with CCIP (compliance route) | → [references/bridge.md](references/bridge.md#rwa-compliance-routes) |
| Check KYC / verify wallet / compliance check / AML screen | FaroLink ComplianceCheck — `curl` compliance API | → [references/compliance.md](references/compliance.md) |
| Can this wallet trade RWA tokens / is address KYC verified | FaroLink ComplianceCheck — KYC + AML risk query | → [references/compliance.md](references/compliance.md) |
| Track transfer / check delivery / did my bridge arrive | FaroLink TrackDelivery — `curl` status + `cast logs` | → [references/track.md](references/track.md) |
| Check intent status / is my swap done | FaroLink TrackDelivery — intent tracking poll | → [references/track.md](references/track.md) |
| Check balance / how much WPHRS do I have | QueryState — `cast balance` / `cast call` | → [references/query.md](references/query.md) |
| Read pool reserves / liquidity info / TVL | QueryState — `cast call` on pool contracts | → [references/query.md](references/query.md#pool-reserves) |
| Check router fee / what's the swap fee | QueryState — `cast call feeBps()` on Router | → [references/query.md](references/query.md#router-state) |
| List supported tokens / what tokens are available | QueryState — read `assets/tokens.json` | → [references/query.md](references/query.md#token-registry) |
| List supported chains / what chains does FaroLink support | QueryState — read `assets/networks.json` | → [references/query.md](references/query.md#network-info) |
| List bridges / what bridge protocols are available | QueryState — read `assets/bridges.json` | → [references/query.md](references/query.md#bridge-info) |
| Deploy FaroLinkRouter / set up router contract | forge script deploy | → [references/swap.md](references/swap.md#deployment) |
| Verify FaroLinkRouter / verify contract on explorer | forge verify-contract | → [references/swap.md](references/swap.md#verification) |
| Check API health / is FaroLink API running | `curl` health endpoint | → [references/query.md](references/query.md#api-health) |
| Update swap fee / change fee bps | `cast send setFeeBps()` (owner only) | → [references/swap.md](references/swap.md#read-router-state) |
| Change fee recipient | `cast send setFeeRecipient()` (owner only) | → [references/swap.md](references/swap.md#read-router-state) |

## General Error Handling

| Error / CLI Signature | Cause | Fix |
|----------------------|-------|-----|
| `connection refused` | Missing `--rpc-url`; Foundry defaulted to localhost:8545 | Always pass `--rpc-url $RPC` explicitly |
| `insufficient funds` | Wallet balance too low for amount + gas | Run `cast balance --ether` and compare |
| `Slippage exceeded` | Output fell below `minAmountOut` during swap | Increase slippage tolerance or reduce amount |
| `DEX call failed` | Target DEX pool reverted (possibly empty pool) | Verify pool has liquidity via `cast call` |
| `Zero amount` | amountIn was 0 | Provide a non-zero amount |
| `Zero dex` | DEX address was the zero address | Check pool address from route response |
| `Not owner` | Caller is not the contract owner | Only owner can call admin functions |
| `Fee too high` | Attempted to set fee above 100 bps (1%) | Max fee is 100 bps |
| `curl: (7) Failed to connect` | FaroLink API is down or unreachable | Check `$FAROLINK_API` variable; try `curl $FAROLINK_API/health` |
| `RATE_LIMITED` (HTTP 429) | Too many API requests | Wait and retry; max 100 requests per minute |
| `PRIVATE_KEY not set` | Environment variable not exported | Run: `export PRIVATE_KEY=0x...` |
| `forge/cast: command not found` | Foundry not installed | Run: `curl -L https://foundry.paradigm.xyz \| bash && foundryup` |

## Security Reminders

- **Never hardcode private keys** in scripts or commit to git. Always use `$PRIVATE_KEY` env var.
- **Foundry does NOT auto-read env vars.** Always pass `--private-key $PRIVATE_KEY` explicitly.
- **RWA tokens require compliance.** Always run ComplianceCheck before routing regulated assets.
- **Verify contract addresses** against `assets/networks.json` before sending transactions.
- **Check gas estimates** before large transactions with `cast estimate`.

## Write Operation Pre-checks

Every operation that sends a transaction must pass these checks first:

1. **Private Key Check**: Confirm `$PRIVATE_KEY` is set and non-empty
2. **Address Derivation**: Run `cast wallet address --private-key $PRIVATE_KEY` to confirm deployer
3. **Network Check**: Verify RPC responds with `cast chain-id --rpc-url $RPC` (expect `688689`)
4. **Balance Check**: Run `cast balance $DEPLOYER --rpc-url $RPC --ether` to confirm sufficient funds
5. **Gas Estimate**: For swaps, run `cast estimate` to preview gas cost before sending

## API Operation Pre-checks

Every operation that calls the FaroLink API must pass these checks first:

1. **API Health Check**: Run `curl -s $FAROLINK_API/health | jq .status` (expect `"ok"`)
2. **Address Format**: Ensure all addresses are `0x` + 40 hex characters (42 total)
3. **Amount Format**: Ensure amounts are non-negative integers as decimal strings (no `0x`, no decimals)
4. **Chain ID**: Ensure chain IDs are positive integers matching `assets/networks.json`

## Agent Prompt Examples

These examples show how a user might phrase requests and how the agent should route them:

| User Says | Agent Reads | Agent Does |
|-----------|-------------|------------|
| "How much WPHRS would I get for 1000 USDC?" | `assets/tokens.json` → `references/route.md` | Look up USDC (6 decimals) → convert to `1000000000` → `curl POST /v1/quote` → parse `expectedOutput` → convert back to human-readable |
| "Swap 100 USDC for WPHRS" | `references/route.md` → `references/swap.md` | Get quote → extract `poolAddress` + `expectedOutput` → approve → `cast send swap(...)` |
| "Bridge 500 USDC from Ethereum to Pharos" | `references/bridge.md` | Get cross-chain quote with `userAddress` → return `intentPayload` for EIP-712 signing → execute → track |
| "Can my wallet trade USDM?" | `assets/tokens.json` (USDM has `rwa` tag) → `references/compliance.md` | `curl /v1/compliance/$DEPLOYER?chainId=688689` → check `isKYCed` + `amlRisk` → report status |
| "Did my transfer arrive?" | `references/track.md` | `curl /v1/status/$TRACKING_HASH` → parse status → if `DELIVERED`, show tx details |
| "What's the current swap fee?" | `references/query.md` | `cast call feeBps()(uint16)` → convert to percentage |
| "List supported tokens on Pharos" | `assets/tokens.json` | Read JSON file → display table of tokens with symbols, addresses, decimals |

## Quick Reference — All Commands at a Glance

```bash
# ── SETUP ──────────────────────────────────────────────────────────
export PRIVATE_KEY=0x...
export RPC=https://testnet.dplabs-internal.com
export DEPLOYER=$(cast wallet address --private-key $PRIVATE_KEY)
export FAROLINK_API=https://api.farolink.xyz
export FAROLINK_ROUTER=0xD499C6681e5496e69434C97e9B52C61Da62d4Fd6

# ── QUERY (free — no gas) ──────────────────────────────────────────
cast balance $DEPLOYER --rpc-url $RPC --ether
cast call <token> "balanceOf(address)(uint256)" $DEPLOYER --rpc-url $RPC
cast call $FAROLINK_ROUTER "feeBps()(uint16)" --rpc-url $RPC
cast call $FAROLINK_ROUTER "feeRecipient()(address)" --rpc-url $RPC
cast call $FAROLINK_ROUTER "owner()(address)" --rpc-url $RPC

# ── ROUTE QUOTE (via API) ──────────────────────────────────────────
curl -s -X POST "$FAROLINK_API/v1/quote" \
  -H "Content-Type: application/json" \
  -d '{"fromChain":688689,"toChain":688689,"fromToken":"<addr>","toToken":"<addr>","amountIn":"<wei>"}' | jq .

# ── SWAP (on-chain) ────────────────────────────────────────────────
cast send <token> "approve(address,uint256)" $FAROLINK_ROUTER <amount> --private-key $PRIVATE_KEY --rpc-url $RPC
cast send $FAROLINK_ROUTER "swap(address,address,uint256,uint256,address,bytes)" \
  <tokenIn> <tokenOut> <amountIn> <minOut> <dex> <swapData> --private-key $PRIVATE_KEY --rpc-url $RPC

# ── COMPLIANCE CHECK ───────────────────────────────────────────────
curl -s "$FAROLINK_API/v1/compliance/$DEPLOYER?chainId=688689" | jq .

# ── BRIDGE (via API) ───────────────────────────────────────────────
curl -s -X POST "$FAROLINK_API/v1/execute" -H "Content-Type: application/json" -d '{"intent":{...signed...}}' | jq .

# ── TRACK DELIVERY ─────────────────────────────────────────────────
curl -s "$FAROLINK_API/v1/status/<tracking_hash>" | jq .

# ── HEALTH CHECK ───────────────────────────────────────────────────
curl -s "$FAROLINK_API/health" | jq .
```
