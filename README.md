# FaroLink Skill Engine 🌊🤖

### AI Agent Skills for Cross-Chain Liquidity Routing on Pharos

> **Pharos Skill-to-Agent Dual Cascade Hackathon — Phase 1 Submission**  
> Built by [Stephen Benti](https://github.com/stephenbenti) · June 2026

---

## What is This?

FaroLink Skill Engine is a **Pharos Skill Engine extension** that gives AI agents the ability to perform cross-chain token routing, swaps, bridging, RWA compliance checking, and delivery tracking on the Pharos Network.

It packages the entire [FaroLink](https://farolink.xyz) cross-chain routing infrastructure — 109 pool pairs, 7 chains, 7 bridge protocols, 22+ tokens — as **6 composable, reusable Skills** that any AI agent can invoke.

### Why This Matters

Pharos has deployed 22+ RWA tokens on Atlantic testnet. These tokens have **no routing layer** — without FaroLink, they are isolated liquidity islands. This Skill Engine lets AI agents autonomously:

- Find optimal swap routes across chains
- Execute on-chain swaps with MEV protection
- Bridge tokens through 7 protocols (including CCIP for regulated assets)
- Verify wallet compliance before RWA trades
- Track cross-chain delivery to completion

---

## Architecture

```
User → AI Agent → SKILL.md → references/*.md → cast/curl commands → Pharos Network
                      ↓                               ↓
                assets/*.json                   FaroLinkRouter (deployed)
                (tokens, chains,                0xD499C6681e5496e69434C97e9B52C61Da62d4Fd6
                 bridges config)                     ↓
                                            FaroLink API (live)
                                            api.farolink.xyz
```

---

## The 6 Skills

| Skill | What It Does | Method |
|-------|-------------|--------|
| **RouteQuote** | Find optimal cross-chain swap routes across 109 pool pairs | `curl` FaroLink API |
| **ExecuteSwap** | Swap tokens on Pharos via FaroLinkRouter contract | `cast send` |
| **CrossChainBridge** | Bridge tokens between chains using intent-based execution | `curl` + EIP-712 |
| **ComplianceCheck** | Verify wallet KYC/AML status for RWA token trading | `curl` compliance API |
| **TrackDelivery** | Track cross-chain transfer delivery status | `curl` + `cast logs` |
| **QueryState** | Read balances, pool reserves, fees, token/chain info | `cast call` / `cast balance` |

---

## Quick Start

### 1. Prerequisites

```bash
# Install Foundry
curl -L https://foundry.paradigm.xyz | bash
source ~/.zshenv && foundryup

# Verify
cast --version
forge --version
```

### 2. Configure Environment

```bash
export PRIVATE_KEY=0xYOUR_PRIVATE_KEY
export RPC=https://testnet.dplabs-internal.com
export DEPLOYER=$(cast wallet address --private-key $PRIVATE_KEY)
export FAROLINK_API=https://api.farolink.xyz
export FAROLINK_ROUTER=0xD499C6681e5496e69434C97e9B52C61Da62d4Fd6
```

### 3. Test It

```bash
# Check API health
curl -s $FAROLINK_API/health | jq .

# Check your PHRS balance
cast balance $DEPLOYER --rpc-url $RPC --ether

# Get a swap quote
curl -s -X POST "$FAROLINK_API/v1/quote" \
  -H "Content-Type: application/json" \
  -d '{
    "fromChain": 688689,
    "toChain": 688689,
    "fromToken": "0xe0be08c77f415f577a1b3a9ad7a1df1479564ec8",
    "toToken": "0x838800b758277CC111B2d48Ab01e5E164f8E9471",
    "amountIn": "1000000000"
  }' | jq .

# Read router fee
cast call $FAROLINK_ROUTER "feeBps()(uint16)" --rpc-url $RPC
```

### 4. Give It to Your AI Agent

Point your AI agent (Claude, GPT, Cursor, etc.) to `SKILL.md` as its entry point. The agent will read the Capability Index and use the reference files to execute commands.

---

## File Structure

```
farolink-skill-engine/
├── SKILL.md                         ← AI agent entry point
├── README.md                        ← You are here
│
├── assets/
│   ├── networks.json                ← 7 chains: RPC, chain IDs, explorer URLs
│   ├── tokens.json                  ← 22+ tokens with addresses and decimals
│   ├── bridges.json                 ← 7 bridge protocols with fees
│   └── contracts/
│       ├── FaroLinkRouter.sol       ← Deployed on Pharos Atlantic
│       └── FeeCollector.sol         ← Fee infrastructure
│
├── references/
│   ├── route.md                     ← RouteQuote skill
│   ├── swap.md                      ← ExecuteSwap skill
│   ├── bridge.md                    ← CrossChainBridge skill
│   ├── compliance.md                ← ComplianceCheck skill
│   ├── track.md                     ← TrackDelivery skill
│   └── query.md                     ← QueryState skill
│
├── scripts/
│   ├── deploy-router.sh             ← Deploy FaroLinkRouter
│   └── verify-router.sh             ← Verify on Pharos Scan
│
└── examples/
    ├── demo-swap.sh                 ← End-to-end swap walkthrough
    └── demo-compliance.sh           ← Compliance check walkthrough
```

---

## Live Infrastructure

| Component | Status | Link |
|-----------|--------|------|
| FaroLink API | ✅ Live | [api.farolink.xyz](https://api.farolink.xyz) |
| Swap UI | ✅ Live | [farolink.xyz](https://farolink.xyz) |
| API Docs (Swagger) | ✅ Live | [api.farolink.xyz/api-docs](https://api.farolink.xyz/api-docs) |
| FaroLinkRouter Contract | ✅ Deployed | [atlantic.pharosscan.xyz](https://atlantic.pharosscan.xyz/address/0xD499C6681e5496e69434C97e9B52C61Da62d4Fd6) |
| SDK | ✅ Published | `npm i @farolink/sdk@1.1.0` |
| Goldsky Indexer | ✅ Live | 28,810+ rows processed |
| Redis Liquidity Graph | ✅ Live | 109 pool pairs, 7 chains |

---

## Supported Chains (7)

| Chain | Chain ID | Real Data | DEX Pools |
|-------|----------|-----------|-----------|
| **Pharos Atlantic** | 688689 | ✅ Real on-chain | 67 |
| Ethereum | 1 | Demo reserves | 9 |
| Arbitrum | 42161 | Demo reserves | 7 |
| Base | 8453 | Demo reserves | 7 |
| Polygon | 137 | Demo reserves | 7 |
| Optimism | 10 | Demo reserves | 6 |
| BSC | 56 | Demo reserves | 6 |

---

## Supported Bridges (7)

| Bridge | Fee | RWA Compliant | Use Case |
|--------|-----|---------------|----------|
| Pharos Native Mailbox | 0.01% | ❌ | Fastest Pharos ↔ EVM |
| deBridge DLN | 0.03% | ❌ | General |
| LayerZero v2 | 0.05% | ❌ | General |
| Circle CCTP | 0% | ❌ | USDC only |
| **Chainlink CCIP** | 0.08% | ✅ | **RWA compliance route** |
| Axelar | 0.06% | ❌ | General |
| Wormhole | 0.08% | ❌ | General |

---

## Smart Contracts

| Contract | Network | Address |
|----------|---------|---------|
| FaroLinkRouter | Pharos Atlantic (688689) | `0xD499C6681e5496e69434C97e9B52C61Da62d4Fd6` |
| Deploy TX | Pharos Atlantic | `0x79978d436b5e767fcdb2a8624a1080d0102412058be9e8baa19092fd0dc885a9` |

---

## Hackathon Alignment

| Judging Criteria | How FaroLink Addresses It |
|-----------------|--------------------------|
| **Originality** | Only cross-chain swap routing skill in the ecosystem. ComplianceCheck is unique — no other submission has KYC/AML verification. |
| **Technical Quality** | Production-grade: deployed contract, live API, published SDK, real Goldsky indexing. |
| **Practical Use Case** | Every DeFi agent needs swap/bridge. This is the most universally reusable skill possible. |
| **Reusability** | 6 composable skills. Phase 2 agents can import any combination for DeFi, payments, RWA trading. |
| **Deployed on Pharos** | Contract live on Atlantic. API serving real pool data from 67 on-chain pools. |
| **Documentation** | Full Pharos Skill Engine format with SKILL.md, reference files, asset files. |
| **Ecosystem Alignment** | FaroLink IS the liquidity routing layer Pharos's RealFi thesis requires. |

---

## Related Repositories

- **FaroLink Core**: [github.com/SantioNetwork/farolink](https://github.com/SantioNetwork/farolink) — Full infrastructure (API, Router, Indexer, Executor, SDK, Frontend)

---

## About the Builder

**Stephen Benti** — Solo founder & full-stack blockchain engineer.

Every line of FaroLink — from the Goldsky indexer pipeline to the Dijkstra pathfinder to the EIP-712 signing SDK — was built by one person. This Skill Engine packages that production infrastructure into reusable AI agent capabilities.

> *"Pharos has deployed the RWA tokens. FaroLink is the routing layer that makes them move. This Skill Engine is how AI agents access that routing."*

---

*Built for the Pharos Skill-to-Agent Dual Cascade Hackathon · Powered by Foundry + FaroLink API*
