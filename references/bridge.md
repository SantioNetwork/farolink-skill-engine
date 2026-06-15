# FaroLink CrossChainBridge — Operation Instructions

> Network Configuration: `$RPC` and `$FAROLINK_API` are read from assets/networks.json.
> Private Key: Pass explicitly via `--private-key $PRIVATE_KEY`.
> Bridge protocols are listed in `assets/bridges.json`.

---

## Execute Cross-Chain Bridge Transfer

### Overview
Bridges tokens from one chain to another using the FaroLink intent-based execution system. The flow is:
1. Get a route quote with `userAddress` to generate an `intentPayload`
2. The user signs the intent payload using EIP-712 typed data
3. Submit the signed intent to the executor for cross-chain delivery
4. Track delivery status until `DELIVERED`

This skill uses the FaroLink API for route computation and intent execution. The executor handles all bridge protocol interactions (Pharos Native, deBridge, LayerZero, CCTP, CCIP, Axelar, Wormhole).

### Step 1 — Get Route Quote with Intent Payload

```bash
QUOTE=$(curl -s -X POST "$FAROLINK_API/v1/quote" \
  -H "Content-Type: application/json" \
  -d '{
    "fromChain": <source_chain_id>,
    "toChain": <destination_chain_id>,
    "fromToken": "<source_token_address>",
    "toToken": "<destination_token_address>",
    "amountIn": "<amount_in_wei>",
    "userAddress": "'$DEPLOYER'"
  }')

echo $QUOTE | jq .intentPayload
```

### Step 2 — Sign the Intent (EIP-712)

> **Important**: The intent must be signed using EIP-712 typed data. This cannot be done with `cast` alone.
> The user must sign using a wallet (MetaMask, ethers.js, viem) or the FaroLink SDK.
>
> If the user provides a pre-signed intent (with `signature` field), skip to Step 3.
> If the intent is unsigned, return the `intentPayload` and instruct the user to sign it externally.

**EIP-712 Domain:**
```json
{
  "name": "FaroLink",
  "version": "1",
  "chainId": <sourceChainId>
}
```

**EIP-712 Types:**
```json
{
  "BridgingIntent": [
    { "name": "sourceUserAddress", "type": "address" },
    { "name": "destinationUserAddress", "type": "address" },
    { "name": "sourceToken", "type": "address" },
    { "name": "destinationToken", "type": "address" },
    { "name": "amountIn", "type": "uint256" },
    { "name": "minAmountOut", "type": "uint256" },
    { "name": "sourceChainId", "type": "uint256" },
    { "name": "targetChainId", "type": "uint256" },
    { "name": "deadline", "type": "uint256" }
  ]
}
```

**Using ethers.js v6 to sign (example):**
```javascript
const signature = await signer.signTypedData(domain, types, intentPayload);
```

### Step 3 — Submit Signed Intent for Execution

```bash
curl -s -X POST "$FAROLINK_API/v1/execute" \
  -H "Content-Type: application/json" \
  -d '{
    "intent": {
      "sourceUserAddress": "<address>",
      "destinationUserAddress": "<address>",
      "sourceToken": "<address>",
      "destinationToken": "<address>",
      "amountIn": "<wei_string>",
      "minAmountOut": "<wei_string>",
      "sourceChainId": <chain_id>,
      "targetChainId": <chain_id>,
      "deadline": <unix_timestamp>,
      "signature": "<0x_hex_signature>"
    }
  }' | jq .
```

### Step 4 — Track Delivery

```bash
# Extract tracking hash from execute response
TRACKING_HASH="<tracking_hash_from_step_3>"

# Poll for status
curl -s "$FAROLINK_API/v1/status/$TRACKING_HASH" | jq .
```

See [references/track.md](track.md) for full tracking instructions.

### Parameters (Execute)

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `intent.sourceUserAddress` | address | Yes | Signer's wallet address |
| `intent.destinationUserAddress` | address | Yes | Recipient on destination chain |
| `intent.sourceToken` | address | Yes | Token on source chain |
| `intent.destinationToken` | address | Yes | Token on destination chain |
| `intent.amountIn` | string | Yes | Amount in wei (decimal string) |
| `intent.minAmountOut` | string | Yes | Minimum output in wei (slippage floor) |
| `intent.sourceChainId` | number | Yes | Source chain ID |
| `intent.targetChainId` | number | Yes | Destination chain ID |
| `intent.deadline` | number | Yes | Unix timestamp (seconds) — max 2 hours from now |
| `intent.signature` | string | Yes | EIP-712 signature (0x + 130 hex chars) |

### Output Parsing

| Field | Description |
|-------|-------------|
| `intentHash` | Deterministic hash of the signed intent |
| `trackingHash` | Use for status polling via `/v1/status/<hash>` |
| `txHash` | On-chain transaction hash (if already broadcasted) |
| `status` | Current status: `PENDING`, `BROADCASTING`, `DELIVERED`, `FAILED` |

### Error Handling

| Error Signature | Cause | Suggested Action |
|----------------|-------|------------------|
| HTTP 400 `"Intent is missing a signature"` | No signature field | Sign the intent first (Step 2) |
| HTTP 400 `"Intent signature is malformed"` | Bad signature format | Must be 0x + ≥130 hex chars |
| HTTP 400 `"deadline has already passed"` | Deadline expired | Generate new quote with fresh deadline |
| HTTP 400 `"deadline is too far in the future"` | Deadline > 2 hours | Set deadline within 2-hour window |
| HTTP 409 `"Replay rejected"` | Intent already submitted | Use the existing `trackingHash` to track |
| HTTP 429 | Rate limited | Wait and retry |

> **Agent Guidelines**:
> 1. Complete API Operation Pre-checks (see SKILL.md)
> 2. Get route quote with `userAddress` to generate `intentPayload` (Step 1)
> 3. Check if user has a pre-signed intent — if yes, skip to Step 3
> 4. If intent is unsigned, return the `intentPayload` JSON and EIP-712 domain/types to the user
> 5. Instruct user to sign with their wallet and provide back the signature
> 6. Submit signed intent (Step 3) and extract `trackingHash`
> 7. Track delivery (Step 4) — see [references/track.md](track.md)

---

## RWA Compliance Routes

### Overview
Regulated tokens (USDM, USDY, S-UST, AQ-TPC, P-stNova, etc.) **require** KYC-verified wallets and must route through Chainlink CCIP for cross-chain transfers. The routing engine automatically selects CCIP for RWA tokens.

### Pre-Flight Compliance Check

Before bridging RWA tokens, always run a compliance check:

```bash
# Check wallet compliance
curl -s "$FAROLINK_API/v1/compliance/$DEPLOYER?chainId=688689" | jq .
```

If `isKYCed` is `false` or `amlRisk` is `high`, the bridge will be rejected. See [references/compliance.md](compliance.md).

> **Agent Guidelines**:
> 1. Check if any token in the route has an "rwa" tag in `assets/tokens.json`
> 2. If yes, run compliance check BEFORE requesting route quote
> 3. If compliance fails, inform user they need KYC verification
> 4. The router will automatically use CCIP for RWA tokens — no manual override needed
