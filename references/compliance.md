# FaroLink ComplianceCheck — Operation Instructions

> Network Configuration: `$FAROLINK_API` is read from assets/networks.json.
> This is a READ-ONLY operation — no private key or gas required.

---

## Check Wallet KYC/AML Compliance

### Overview
Queries the FaroLink compliance engine to determine whether a wallet address is KYC-verified and AML-cleared for trading RWA (Real-World Asset) tokens on Pharos. This is **required** before routing regulated tokens like USDM, USDY, S-UST, AQ-TPC, P-stNova, and all term RWA products (SS-UST-30JUN2026, etc.).

RWA tokens on Pharos must route through Chainlink CCIP for cross-chain transfers. Wallets that fail compliance checks will have their bridge transactions rejected.

### Command Template

```bash
curl -s "$FAROLINK_API/v1/compliance/<wallet_address>?chainId=<chain_id>" | jq .
```

### Parameters

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `wallet_address` | address (path) | Yes | EVM wallet address to check (0x + 40 hex) |
| `chainId` | number (query) | No | Chain ID to check compliance for (default: 1 = Ethereum) |

### Output Parsing

| Field | Type | Description |
|-------|------|-------------|
| `address` | string | The queried wallet address |
| `chainId` | number | The queried chain ID |
| `isKYCed` | boolean | Whether the address has completed KYC verification |
| `amlRisk` | string | AML risk level: `"low"`, `"medium"`, or `"high"` |
| `isRwa` | boolean | Whether the address is flagged for RWA-only routes |
| `requiredBridges` | string[] | Bridge venues required for this address's compliance profile |
| `jurisdictions` | string[] | Permitted trading jurisdictions |

### Decision Logic

```
IF isKYCed == true AND amlRisk == "low":
  → Wallet can trade ALL tokens including RWA
  → Cross-chain RWA transfers will use CCIP automatically

IF isKYCed == true AND amlRisk == "medium":
  → Wallet can trade standard tokens
  → RWA trades may require additional verification
  → Inform user of elevated risk status

IF isKYCed == false OR amlRisk == "high":
  → Wallet CANNOT trade RWA tokens
  → Standard DeFi tokens (USDC, WETH, etc.) are still available
  → Inform user to complete KYC at the Pharos portal
```

### Error Handling

| Error Signature | Cause | Suggested Action |
|----------------|-------|------------------|
| HTTP 400 `"Invalid address"` | Address format wrong | Verify 0x + 40 hex chars |
| HTTP 404 `"No compliance data"` | Address has no compliance record | Address needs to complete KYC registration |
| HTTP 429 | Rate limited | Wait and retry |

### Example — Check Compliance Before RWA Swap

```bash
# Step 1: Check compliance
COMPLIANCE=$(curl -s "$FAROLINK_API/v1/compliance/$DEPLOYER?chainId=688689")
IS_KYCED=$(echo $COMPLIANCE | jq -r .isKYCed)
AML_RISK=$(echo $COMPLIANCE | jq -r .amlRisk)

echo "KYC Status: $IS_KYCED"
echo "AML Risk: $AML_RISK"

# Step 2: Only proceed if compliant
if [ "$IS_KYCED" = "true" ] && [ "$AML_RISK" = "low" ]; then
  echo "✅ Wallet is compliant for RWA trading"
  # Proceed to route quote...
else
  echo "❌ Wallet is NOT compliant for RWA trading"
  echo "Standard DeFi tokens are still available"
fi
```

> **Agent Guidelines**:
> 1. Complete API Operation Pre-checks (see SKILL.md)
> 2. Check if the user's intended tokens have "rwa" tag in `assets/tokens.json`
> 3. If RWA tokens are involved, run compliance check BEFORE any route/swap operation
> 4. Parse response and explain compliance status to user in plain language
> 5. If not compliant, suggest alternative non-RWA token pairs
> 6. If compliant, note that CCIP will be auto-selected for cross-chain RWA routes
> 7. Always mention that this is a Pharos-specific compliance requirement, not a FaroLink restriction
