# FaroLink RouteQuote — Operation Instructions

> Network Configuration: `$RPC` and `$FAROLINK_API` are read from assets/networks.json.
> This skill uses the FaroLink REST API for route computation (off-chain Dijkstra pathfinding).

---

## Get Optimal Route Quote

### Overview
Queries the FaroLink routing engine to find the optimal path for swapping or bridging tokens between chains. The router runs Dijkstra pathfinding across 109 pool pairs on 7 chains, considering fees, slippage, and latency. Returns the best route with expected output, price impact, hops, and an optional signable intent payload.

### Command Template

```bash
curl -s -X POST "$FAROLINK_API/v1/quote" \
  -H "Content-Type: application/json" \
  -d '{
    "fromChain": <source_chain_id>,
    "toChain": <destination_chain_id>,
    "fromToken": "<source_token_address>",
    "toToken": "<destination_token_address>",
    "amountIn": "<amount_in_wei>",
    "userAddress": "<signer_wallet_address>",
    "slippageToleranceBps": 50
  }' | jq .
```

### Parameters

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `fromChain` | number | Yes | Source chain ID (e.g. 1 = Ethereum, 688689 = Pharos) |
| `toChain` | number | Yes | Destination chain ID |
| `fromToken` | string | Yes | ERC-20 token address on source chain (0x + 40 hex) |
| `toToken` | string | Yes | ERC-20 token address on destination chain |
| `amountIn` | string | Yes | Amount in wei as decimal string (no 0x prefix) |
| `userAddress` | string | No | Sender wallet address. Required to receive `intentPayload` |
| `destinationUserAddress` | string | No | Distinct recipient address (defaults to `userAddress`) |
| `slippageToleranceBps` | number | No | Max slippage in basis points (default: 50 = 0.5%) |

### Output Parsing

| Field | Description |
|-------|-------------|
| `amountIn` | Input amount echoed back (wei string) |
| `expectedOutput` | Best-path expected output (wei string) |
| `totalGasEstimated` | Cumulative gas estimate (gas units) |
| `priceImpactBps` | Price impact in basis points |
| `routeScore` | Quality score 0–100 (higher is better) |
| `hops` | Array of route segments with venue, tokens, and estimates |
| `hops[].venue` | Venue type: `dex_pool`, `pharos-native`, `layerzero`, etc. |
| `hops[].poolAddress` | DEX pool contract address (for `dex_pool` hops) |
| `hops[].estimatedOutput` | Expected output for this hop (wei string) |
| `hops[].bridgeFee` | Bridge fee in wei (only for cross-chain hops) |
| `mevProtection.riskLevel` | MEV risk: `low`, `medium`, or `high` |
| `mevProtection.usePrivateRpc` | Whether to use private RPC for submission |
| `intentPayload` | Pre-built EIP-712 intent ready to sign (if `userAddress` provided) |

### Error Handling

| Error Signature | Cause | Suggested Action |
|----------------|-------|------------------|
| HTTP 400 `"Invalid token address"` | Token address format wrong | Verify 0x + 40 hex chars |
| HTTP 400 `"amountIn must be greater than zero"` | Amount was 0 | Provide positive amount |
| HTTP 404 `"No route found"` | No viable path between tokens | Try different token pair or check if pool exists |
| HTTP 429 `"Rate limited"` | Too many requests | Wait 60 seconds and retry |
| HTTP 500 | Router service error | Retry after a few seconds |

> **Agent Guidelines**:
> 1. Complete API Operation Pre-checks (see SKILL.md)
> 2. Look up token addresses from `assets/tokens.json` if user provides symbols
> 3. Convert human amounts to wei: multiply by 10^decimals (e.g., 1000 USDC = "1000000000" with 6 decimals)
> 4. Include `userAddress` if the user wants to execute the swap (generates signable intent)
> 5. Parse response — show human-readable amounts by dividing by 10^decimals
> 6. If route has multiple hops, explain each step to the user
> 7. Highlight if `mevProtection.isAtRisk` is true

---

## Same-Chain Route Quote (Pharos DEX Swap)

### Overview
For swaps within Pharos (fromChain == toChain == 688689), the route will consist of one or more `dex_pool` hops. The returned `intentPayload` is not needed — use `cast send` to the FaroLinkRouter directly. See [references/swap.md](swap.md).

### Command Template

```bash
# Same-chain quote (no userAddress needed — we'll use cast send directly)
curl -s -X POST "$FAROLINK_API/v1/quote" \
  -H "Content-Type: application/json" \
  -d '{
    "fromChain": 688689,
    "toChain": 688689,
    "fromToken": "0xe0be08c77f415f577a1b3a9ad7a1df1479564ec8",
    "toToken": "0x838800b758277CC111B2d48Ab01e5E164f8E9471",
    "amountIn": "1000000000"
  }' | jq .
```

> **Agent Guidelines**:
> 1. For same-chain swaps, extract the `poolAddress` from the first hop
> 2. Use `expectedOutput` to set `minAmountOut` (apply slippage)
> 3. Proceed to [references/swap.md](swap.md) to execute via `cast send`
