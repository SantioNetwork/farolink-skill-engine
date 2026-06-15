# FaroLink QueryState — Operation Instructions

> Network Configuration: `$RPC` and `$FAROLINK_API` are read from assets/networks.json.
> All operations in this file are READ-ONLY — no private key or gas required.

---

## Native PHRS Balance

### Command Template

```bash
cast balance <address> --rpc-url $RPC --ether
```

### Parameters

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `address` | address | Yes | Wallet address to check (0x + 40 hex) |

### Output Parsing

| Field | Description |
|-------|-------------|
| Single number | Balance in PHRS (ether units) |

---

## ERC-20 Token Balance

### Command Template

```bash
cast call <token_address> "balanceOf(address)(uint256)" <wallet_address> --rpc-url $RPC
```

### Parameters

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `token_address` | address | Yes | ERC-20 token contract address |
| `wallet_address` | address | Yes | Wallet to check balance for |

### Output Parsing

| Field | Description |
|-------|-------------|
| Single uint256 | Balance in token's smallest unit (wei). Divide by 10^decimals for human-readable. |

### Example — Check USDC Balance

```bash
# USDC on Pharos Atlantic (6 decimals)
cast call 0xe0be08c77f415f577a1b3a9ad7a1df1479564ec8 \
  "balanceOf(address)(uint256)" $DEPLOYER --rpc-url $RPC
# Output: 1000000000 → 1000 USDC
```

---

## Router State

### Check Current Swap Fee

```bash
cast call $FAROLINK_ROUTER "feeBps()(uint16)" --rpc-url $RPC
# Output: 30 → 0.30% fee
```

### Check Fee Recipient

```bash
cast call $FAROLINK_ROUTER "feeRecipient()(address)" --rpc-url $RPC
```

### Check Max Fee Cap

```bash
cast call $FAROLINK_ROUTER "MAX_FEE_BPS()(uint16)" --rpc-url $RPC
# Output: 100 → max 1% fee
```

### Check Contract Owner

```bash
cast call $FAROLINK_ROUTER "owner()(address)" --rpc-url $RPC
```

---

## Pool Reserves

### Overview
DEX pool reserves can be queried to check liquidity depth. Pool addresses come from route quote responses (`hops[].poolAddress`).

### Check Pool Reserves (UniV2-style)

```bash
cast call <pool_address> "getReserves()(uint112,uint112,uint32)" --rpc-url $RPC
```

### Output Parsing

| Field | Description |
|-------|-------------|
| First uint112 | Reserve of token0 (in wei) |
| Second uint112 | Reserve of token1 (in wei) |
| uint32 | Block timestamp of last update |

### Check Pool Token Pair

```bash
# Token 0
cast call <pool_address> "token0()(address)" --rpc-url $RPC

# Token 1
cast call <pool_address> "token1()(address)" --rpc-url $RPC
```

---

## Token Registry

### Overview
The token registry is stored in `assets/tokens.json`. Read it to resolve token symbols to addresses, get decimal info, and identify RWA tokens.

### Agent Instructions
1. Read `assets/tokens.json` to get the token list
2. Find the token by symbol or address
3. Note the `decimals` field for amount conversion
4. Check `tags` array for `"rwa"` — if present, compliance check is required

---

## Network Info

### Overview
Network configuration is stored in `assets/networks.json`. Read it to get RPC URLs, chain IDs, and explorer URLs.

### Verify Network Connection

```bash
cast chain-id --rpc-url $RPC
# Expected: 688689 (Pharos Atlantic)
```

### Get Current Block Number

```bash
cast block-number --rpc-url $RPC
```

### Get Gas Price

```bash
cast gas-price --rpc-url $RPC
```

---

## Bridge Info

### Overview
Bridge protocol details are stored in `assets/bridges.json`. Read it to compare fees, latency, and RWA compliance requirements.

### Agent Instructions
1. Read `assets/bridges.json` to list available bridges
2. Compare `feeBps` and `latencyMs` for the user
3. Note `rwaCompliant: true` bridges — only these can carry regulated tokens
4. The routing engine auto-selects the optimal bridge, but users can review options

---

## API Health

### Check FaroLink API Status

```bash
curl -s "$FAROLINK_API/health" | jq .
```

### Output Parsing

| Field | Description |
|-------|-------------|
| `status` | Overall health: `"ok"` or `"degraded"` |
| `apiGateway` | API gateway status |
| `db` | Database connection status |
| `redis` | Redis cache status |

> **Agent Guidelines**:
> 1. For balance queries, look up token decimals from `assets/tokens.json`
> 2. Convert wei to human-readable: value / 10^decimals
> 3. For router state, explain fee in percentage: feeBps / 100 = percentage
> 4. Always show explorer link: `https://atlantic.pharosscan.xyz/address/<address>`
> 5. For health checks, if any component is not `"ok"`, warn the user
