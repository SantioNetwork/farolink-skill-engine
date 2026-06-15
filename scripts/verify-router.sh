#!/bin/bash
# verify-router.sh — Verify FaroLinkRouter on Pharos Scan
# Usage: ./scripts/verify-router.sh <CONTRACT_ADDRESS>

set -e

CONTRACT_ADDRESS="${1:-0xD499C6681e5496e69434C97e9B52C61Da62d4Fd6}"
RPC="${RPC:-https://testnet.dplabs-internal.com}"
FEE_BPS="${FEE_BPS:-30}"

if [ -z "$PRIVATE_KEY" ]; then
  echo "❌ Error: PRIVATE_KEY not set"
  exit 1
fi

DEPLOYER=$(cast wallet address --private-key $PRIVATE_KEY)

echo "── Verifying FaroLinkRouter ──"
echo "   Contract: $CONTRACT_ADDRESS"
echo "   Chain ID: 688689"

# Wait for indexer
echo "⏳ Waiting 10 seconds for indexer..."
sleep 10

forge verify-contract $CONTRACT_ADDRESS \
  assets/contracts/FaroLinkRouter.sol:FaroLinkRouter \
  --chain-id 688689 \
  --verifier-url https://api.socialscan.io/pharos-atlantic-testnet/v1/explorer/command_api/contract \
  --verifier blockscout \
  --constructor-args $(cast abi-encode "constructor(uint16,address)" $FEE_BPS $DEPLOYER)

echo ""
echo "✅ Verification complete!"
echo "🔗 View on Pharos Scan: https://atlantic.pharosscan.xyz/address/$CONTRACT_ADDRESS"
