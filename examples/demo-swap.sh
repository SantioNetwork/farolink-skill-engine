#!/bin/bash
# demo-swap.sh — End-to-end swap demonstration using FaroLink Skills
# This demonstrates the full flow: query → route → swap → verify

set -e

echo "╔════════════════════════════════════════════════════════╗"
echo "║  FaroLink Skill Engine — Swap Demo                    ║"
echo "║  Cross-chain routing on Pharos Atlantic Testnet       ║"
echo "╚════════════════════════════════════════════════════════╝"
echo ""

# ── Configuration ────────────────────────────────────────────────────────────
RPC="${RPC:-https://testnet.dplabs-internal.com}"
FAROLINK_API="${FAROLINK_API:-https://api.farolink.xyz}"
FAROLINK_ROUTER="${FAROLINK_ROUTER:-0xD499C6681e5496e69434C97e9B52C61Da62d4Fd6}"

# Token addresses on Pharos Atlantic
USDC="0xe0be08c77f415f577a1b3a9ad7a1df1479564ec8"
WPHRS="0x838800b758277CC111B2d48Ab01e5E164f8E9471"

echo "── Step 1: Check API Health ──"
HEALTH=$(curl -s "$FAROLINK_API/health")
echo "API Status: $(echo $HEALTH | jq -r .status)"
echo ""

echo "── Step 2: Check Router State ──"
FEE=$(cast call $FAROLINK_ROUTER "feeBps()(uint16)" --rpc-url $RPC)
echo "Router Fee: ${FEE} bps ($(echo "scale=2; $FEE/100" | bc)%)"
echo "Router Owner: $(cast call $FAROLINK_ROUTER 'owner()(address)' --rpc-url $RPC)"
echo ""

echo "── Step 3: Get Swap Quote (1000 USDC → WPHRS) ──"
QUOTE=$(curl -s -X POST "$FAROLINK_API/v1/quote" \
  -H "Content-Type: application/json" \
  -d "{
    \"fromChain\": 688689,
    \"toChain\": 688689,
    \"fromToken\": \"$USDC\",
    \"toToken\": \"$WPHRS\",
    \"amountIn\": \"1000000000\"
  }")

echo "Expected Output: $(echo $QUOTE | jq -r .expectedOutput) wei"
echo "Price Impact: $(echo $QUOTE | jq -r .priceImpactBps) bps"
echo "Route Hops: $(echo $QUOTE | jq '.hops | length')"
echo ""

echo "── Step 4: Show Route Details ──"
echo $QUOTE | jq '.hops[] | {venue, fromToken: .fromToken.symbol, toToken: .toToken.symbol, estimatedOutput}'
echo ""

echo "── Step 5: Query Token Balances ──"
echo "USDC Balance: $(cast call $USDC 'balanceOf(address)(uint256)' $DEPLOYER --rpc-url $RPC 2>/dev/null || echo 'N/A (set DEPLOYER)')"
echo "WPHRS Balance: $(cast call $WPHRS 'balanceOf(address)(uint256)' $DEPLOYER --rpc-url $RPC 2>/dev/null || echo 'N/A (set DEPLOYER)')"
echo ""

echo "══════════════════════════════════════════════════════════"
echo "✅ Demo complete!"
echo ""
echo "To execute an actual swap, the agent would:"
echo "  1. Approve router: cast send $USDC 'approve(address,uint256)' $FAROLINK_ROUTER <amount>"
echo "  2. Execute swap:   cast send $FAROLINK_ROUTER 'swap(...)' ..."
echo "  3. Verify on:      https://atlantic.pharosscan.xyz"
echo ""
echo "See references/swap.md for full instructions."
