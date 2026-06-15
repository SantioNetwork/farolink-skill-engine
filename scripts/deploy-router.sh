#!/bin/bash
# deploy-router.sh — Deploy FaroLinkRouter to Pharos Atlantic Testnet
# Usage: ./scripts/deploy-router.sh

set -e

# ── Configuration ────────────────────────────────────────────────────────────
RPC="${RPC:-https://testnet.dplabs-internal.com}"
FEE_BPS="${FEE_BPS:-30}"  # 0.30% default fee

if [ -z "$PRIVATE_KEY" ]; then
  echo "❌ Error: PRIVATE_KEY not set"
  echo "Run: export PRIVATE_KEY=0xYOUR_PRIVATE_KEY"
  exit 1
fi

DEPLOYER=$(cast wallet address --private-key $PRIVATE_KEY)
echo "🔑 Deployer: $DEPLOYER"

# ── Pre-checks ───────────────────────────────────────────────────────────────
echo ""
echo "── Pre-flight checks ──"

CHAIN_ID=$(cast chain-id --rpc-url $RPC)
echo "📡 Chain ID: $CHAIN_ID"

if [ "$CHAIN_ID" != "688689" ]; then
  echo "⚠️  Warning: Expected chain 688689 (Pharos Atlantic), got $CHAIN_ID"
fi

BALANCE=$(cast balance $DEPLOYER --rpc-url $RPC --ether)
echo "💰 Balance: $BALANCE PHRS"

# ── Deploy ───────────────────────────────────────────────────────────────────
echo ""
echo "── Deploying FaroLinkRouter ──"
echo "   Fee: ${FEE_BPS} bps ($(echo "scale=2; $FEE_BPS/100" | bc)%)"
echo "   Fee Recipient: $DEPLOYER"

# Create a temporary deploy script
cat > /tmp/DeployFaroLinkRouter.s.sol << 'EOF'
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import "../assets/contracts/FaroLinkRouter.sol";

contract DeployFaroLinkRouter is Script {
    function run() external {
        uint16 feeBps = uint16(vm.envUint("FEE_BPS"));
        address feeRecipient = vm.envAddress("DEPLOYER");
        
        vm.startBroadcast();
        FaroLinkRouter router = new FaroLinkRouter(feeBps, feeRecipient);
        vm.stopBroadcast();
        
        console.log("FaroLinkRouter deployed at:", address(router));
    }
}
EOF

FEE_BPS=$FEE_BPS DEPLOYER=$DEPLOYER forge script /tmp/DeployFaroLinkRouter.s.sol:DeployFaroLinkRouter \
  --rpc-url $RPC \
  --private-key $PRIVATE_KEY \
  --broadcast

echo ""
echo "✅ Deployment complete!"
echo "📖 Verify with: ./scripts/verify-router.sh <CONTRACT_ADDRESS>"
