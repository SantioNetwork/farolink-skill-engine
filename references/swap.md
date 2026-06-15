# FaroLink ExecuteSwap — Operation Instructions

> Network Configuration: `$RPC` is read from assets/networks.json.
> Private Key: Pass explicitly via `--private-key $PRIVATE_KEY`.
> Contract: FaroLinkRouter at `0xD499C6681e5496e69434C97e9B52C61Da62d4Fd6`

---

## ERC-20 Input Swap

### Overview
Executes a token swap on Pharos through the FaroLinkRouter contract. The router pulls the input token from the user, takes a fee (currently ≤1%), forwards the remainder to the target DEX pool, and returns the output tokens to the user. Requires prior ERC-20 approval to the router.

### Step 1 — Approve Router to Spend Input Token

```bash
cast send <tokenIn_address> \
  "approve(address,uint256)" \
  $FAROLINK_ROUTER <amountIn> \
  --private-key $PRIVATE_KEY \
  --rpc-url $RPC
```

### Step 2 — Get Swap Calldata from DEX Pool

> The `swapData` parameter is the encoded calldata for the DEX pool's swap function.
> Get this from the route quote response (`hops[0].poolAddress` and the pool's swap signature).

```bash
# Example: Encode a Uniswap V2-style swap
SWAP_DATA=$(cast calldata "swapExactTokensForTokens(uint256,uint256,address[],address,uint256)" \
  <amountIn> <minAmountOut> "[<tokenIn>,<tokenOut>]" $DEPLOYER $(date -d "+1 hour" +%s))
```

### Step 3 — Execute Swap

```bash
cast send $FAROLINK_ROUTER \
  "swap(address,address,uint256,uint256,address,bytes)" \
  <tokenIn_address> <tokenOut_address> <amountIn> <minAmountOut> <dex_pool_address> $SWAP_DATA \
  --private-key $PRIVATE_KEY \
  --rpc-url $RPC
```

### Parameters

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `tokenIn` | address | Yes | ERC-20 token being sold |
| `tokenOut` | address | Yes | ERC-20 token being bought |
| `amountIn` | uint256 | Yes | Amount of tokenIn in wei |
| `minAmountOut` | uint256 | Yes | Minimum acceptable output (slippage protection) |
| `dex` | address | Yes | DEX pool contract to route through |
| `swapData` | bytes | Yes | Encoded calldata for the DEX swap function |

### Output Parsing

| Field | Description |
|-------|-------------|
| `transactionHash` | On-chain tx hash — verify on `atlantic.pharosscan.xyz` |
| `status` | `1` = success, `0` = reverted |
| Event: `Swapped(user, tokenIn, tokenOut, amountIn, amountOut, feeTaken, dex)` | Emitted on success |

### Error Handling

| Error Signature | Cause | Suggested Action |
|----------------|-------|------------------|
| `Zero amount` | `amountIn` was 0 | Provide non-zero amount |
| `Zero dex` | DEX address was zero address | Get pool address from route quote |
| `transferFrom failed` | Router not approved or insufficient balance | Run approve step first |
| `DEX call failed` | DEX pool reverted (empty pool, bad calldata) | Verify pool has liquidity; check swapData encoding |
| `Slippage exceeded` | Output below `minAmountOut` | Increase slippage tolerance or reduce trade size |
| `approve failed` | Token doesn't support approve | Verify token address is correct ERC-20 |

> **Agent Guidelines**:
> 1. Complete Write Operation Pre-checks (see SKILL.md)
> 2. Get optimal route from [references/route.md](route.md) first
> 3. Approve router to spend input token (Step 1)
> 4. Calculate `minAmountOut` = `expectedOutput * (10000 - slippageBps) / 10000`
> 5. Estimate gas before sending: `cast estimate $FAROLINK_ROUTER "swap(address,address,uint256,uint256,address,bytes)" ...`
> 6. Execute the swap (Step 3)
> 7. Verify transaction on explorer: `https://atlantic.pharosscan.xyz/tx/<txHash>`
> 8. Show user the Swapped event to confirm output amount

---

## Native Input Swap (PHRS → Token)

### Overview
Swaps native PHRS for an ERC-20 token. No approval needed since PHRS is sent directly with the transaction.

### Command Template

```bash
cast send $FAROLINK_ROUTER \
  "swapNative(address,uint256,address,bytes)" \
  <tokenOut_address> <minAmountOut> <dex_pool_address> $SWAP_DATA \
  --value <amount_in_ether> \
  --private-key $PRIVATE_KEY \
  --rpc-url $RPC
```

### Parameters

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `tokenOut` | address | Yes | ERC-20 token being bought |
| `minAmountOut` | uint256 | Yes | Minimum acceptable output (slippage protection) |
| `dex` | address | Yes | DEX pool contract to route through |
| `swapData` | bytes | Yes | Encoded calldata for the DEX swap function |
| `--value` | ether | Yes | Amount of PHRS to swap (e.g. `0.1ether`) |

### Error Handling

| Error Signature | Cause | Suggested Action |
|----------------|-------|------------------|
| `Zero amount` | msg.value was 0 | Include `--value` flag with amount |
| `Fee send failed` | Fee recipient can't receive PHRS | Contact protocol team |
| `DEX call failed` | DEX pool reverted | Check pool supports native input |
| `Slippage exceeded` | Output below minAmountOut | Increase slippage or reduce amount |

> **Agent Guidelines**:
> 1. Complete Write Operation Pre-checks (see SKILL.md)
> 2. No approval step needed for native PHRS
> 3. Use `--value` flag with the amount to swap
> 4. Rest of flow is same as ERC-20 swap

---

## Read Router State

### Check Current Fee

```bash
cast call $FAROLINK_ROUTER "feeBps()(uint16)" --rpc-url $RPC
```

### Check Fee Recipient

```bash
cast call $FAROLINK_ROUTER "feeRecipient()(address)" --rpc-url $RPC
```

### Check Contract Owner

```bash
cast call $FAROLINK_ROUTER "owner()(address)" --rpc-url $RPC
```

---

## Deployment

### Deploy FaroLinkRouter

```bash
# Pre-checks
cast wallet address --private-key $PRIVATE_KEY
cast balance $DEPLOYER --rpc-url $RPC --ether

# Deploy with 30 bps fee and your address as fee recipient
forge script script/DeployFaroLinkRouter.s.sol:DeployFaroLinkRouter \
  --rpc-url $RPC \
  --private-key $PRIVATE_KEY \
  --broadcast
```

### Verification

```bash
sleep 10
forge verify-contract <contract_address> contracts/FaroLinkRouter.sol:FaroLinkRouter \
  --chain-id 688689 \
  --verifier-url https://api.socialscan.io/pharos-atlantic-testnet/v1/explorer/command_api/contract \
  --verifier blockscout \
  --constructor-args $(cast abi-encode "constructor(uint16,address)" 30 $DEPLOYER)
```

> **Agent Guidelines**:
> 1. Complete Write Operation Pre-checks (see SKILL.md)
> 2. Wait 10 seconds between deploy and verify
> 3. Confirm deployment on `atlantic.pharosscan.xyz`

---

## Admin Operations (Owner Only)

### Update Swap Fee

```bash
cast send $FAROLINK_ROUTER "setFeeBps(uint16)" <new_fee_bps> \
  --private-key $PRIVATE_KEY --rpc-url $RPC
# Example: Set fee to 25 bps (0.25%)
# cast send $FAROLINK_ROUTER "setFeeBps(uint16)" 25 --private-key $PRIVATE_KEY --rpc-url $RPC
```

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `_feeBps` | uint16 | Yes | New fee in basis points (max 100 = 1%) |

### Update Fee Recipient

```bash
cast send $FAROLINK_ROUTER "setFeeRecipient(address)" <new_recipient> \
  --private-key $PRIVATE_KEY --rpc-url $RPC
```

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `_feeRecipient` | address | Yes | New fee recipient address (cannot be zero) |

### Transfer Ownership

```bash
cast send $FAROLINK_ROUTER "transferOwnership(address)" <new_owner> \
  --private-key $PRIVATE_KEY --rpc-url $RPC
```

| Parameter | Type | Required | Description |
|-----------|------|----------|-------------|
| `newOwner` | address | Yes | New owner address (cannot be zero) |

### Error Handling (Admin)

| Error Signature | Cause | Suggested Action |
|----------------|-------|------------------|
| `Not owner` | Caller is not the current owner | Only the owner can call admin functions |
| `Fee too high` | New fee exceeds MAX_FEE_BPS (100) | Maximum fee is 100 bps (1%) |
| `Zero address` | Tried to set fee recipient or owner to 0x0 | Provide a valid non-zero address |

---

## Query Swap Events

### Get Recent Swap Events

```bash
cast logs --from-block 0 --address $FAROLINK_ROUTER \
  "Swapped(address,address,address,uint256,uint256,uint256,address)" \
  --rpc-url $RPC
```

### Event Fields

| Field | Type | Description |
|-------|------|-------------|
| `user` | address (indexed) | The wallet that executed the swap |
| `tokenIn` | address (indexed) | Input token address |
| `tokenOut` | address (indexed) | Output token address |
| `amountIn` | uint256 | Input amount in wei |
| `amountOut` | uint256 | Output amount received in wei |
| `feeTaken` | uint256 | Fee collected in wei |
| `dex` | address | DEX pool used for the swap |

### Get Fee Update Events

```bash
cast logs --from-block 0 --address $FAROLINK_ROUTER \
  "FeeUpdated(uint16,uint16)" \
  --rpc-url $RPC
```

> **Agent Guidelines**:
> 1. Admin operations require `msg.sender == owner`
> 2. Always verify current owner before attempting admin ops: `cast call $FAROLINK_ROUTER "owner()(address)"`
> 3. Fee changes emit `FeeUpdated(oldBps, newBps)` — show both old and new values
