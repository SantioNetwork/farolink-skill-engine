# FaroLink TrackDelivery — Operation Instructions

> Network Configuration: `$RPC` and `$FAROLINK_API` are read from assets/networks.json.
> This is primarily a READ-ONLY operation — no private key required for status checks.

---

## Track Intent Delivery Status

### Overview
After submitting a signed intent via `/v1/execute`, use the returned `trackingHash` to poll for delivery status. The status progresses through: `PENDING` → `BROADCASTING` → `DELIVERED` (or `FAILED`).

### Command Template

```bash
curl -s "$FAROLINK_API/v1/status/<tracking_hash>" | jq .
```

### Parameters

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `tracking_hash` | string (path) | Yes | The `trackingHash` from the execute response (0x + 64 hex) |

### Output Parsing

| Field | Type | Description |
|-------|------|-------------|
| `trackingHash` | string | Echo of the queried tracking hash |
| `status` | string | `PENDING`, `BROADCASTING`, `DELIVERED`, or `FAILED` |
| `bridgeVenue` | string | Bridge protocol used (e.g. `pharos-native`, `cctp`, `ccip`) |
| `sourceChainId` | number | Source chain ID |
| `destinationChainId` | number | Destination chain ID |
| `amount` | string | Amount being transferred (wei string) |
| `feeCollected` | string | Fee collected by FaroLink (wei string) |
| `errorMessage` | string | Error details (only present when `status == "FAILED"`) |
| `createdAt` | string | ISO 8601 timestamp of intent submission |
| `updatedAt` | string | ISO 8601 timestamp of last status change |

### Status Definitions

| Status | Meaning | Action |
|--------|---------|--------|
| `PENDING` | Intent received, awaiting execution | Keep polling (5s interval) |
| `BROADCASTING` | Transaction submitted to destination chain | Keep polling (5s interval) |
| `DELIVERED` | Tokens arrived at destination — complete | ✅ Done — show user the result |
| `FAILED` | Execution failed | Read `errorMessage` for cause |

### Polling Script

```bash
TRACKING_HASH="<tracking_hash>"
MAX_ATTEMPTS=60  # 5 minutes at 5s intervals

for i in $(seq 1 $MAX_ATTEMPTS); do
  STATUS=$(curl -s "$FAROLINK_API/v1/status/$TRACKING_HASH")
  CURRENT=$(echo $STATUS | jq -r .status)
  
  echo "[$i/$MAX_ATTEMPTS] Status: $CURRENT"
  
  if [ "$CURRENT" = "DELIVERED" ]; then
    echo "✅ Transfer delivered!"
    echo $STATUS | jq .
    break
  elif [ "$CURRENT" = "FAILED" ]; then
    echo "❌ Transfer failed!"
    echo $STATUS | jq .errorMessage
    break
  fi
  
  sleep 5
done
```

### Error Handling

| Error Signature | Cause | Suggested Action |
|----------------|-------|------------------|
| HTTP 404 `"Not found"` | Invalid tracking hash | Verify the hash from execute response |
| HTTP 400 `"Invalid tracking hash"` | Bad format | Must be 0x + 64 hex characters |
| `FAILED` status with `errorMessage` | Execution failed on-chain | Read error; may need to retry with higher gas or different bridge |

---

## Verify Delivery On-Chain (cast logs)

### Overview
After `DELIVERED` status, you can independently verify the token arrival on the destination chain by checking on-chain events.

### Check Swap Events on FaroLinkRouter

```bash
cast logs --from-block 0 --address $FAROLINK_ROUTER \
  "Swapped(address,address,address,uint256,uint256,uint256,address)" \
  --rpc-url $RPC | head -20
```

### Check ERC-20 Transfer Events (Token Arrival)

```bash
# Check if destination token was received
cast logs --from-block <block_number> --address <destination_token_address> \
  "Transfer(address,address,uint256)" \
  --rpc-url $RPC | jq .
```

### Check Transaction Receipt

```bash
cast receipt <tx_hash> --rpc-url $RPC
```

> **Agent Guidelines**:
> 1. After execute, extract `trackingHash` from response
> 2. Poll every 5 seconds, max 5 minutes (60 attempts)
> 3. On `DELIVERED`: show user the final status with amounts
> 4. On `FAILED`: show `errorMessage` and suggest retry options
> 5. Optionally verify on-chain with `cast logs` for independent confirmation
> 6. Provide explorer link: `https://atlantic.pharosscan.xyz/tx/<txHash>`
