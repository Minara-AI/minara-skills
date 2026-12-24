# Swap (Buy / Sell)

> Execute commands yourself. Never show CLI and ask the user to run it.
>
> Single-quote every value you fill in, as the templates below do, and write any `'` inside it as `'\''` (see SKILL.md → *Execution notes* → *Shell quoting*).
>
> **⚠️ Your response for a swap request = balance check + summary table + ask "Confirm or Abort?" — then STOP. Do NOT call `minara swap` until the user replies "Confirm" in the next message. This is the #1 cause of safety gate failures.**

## Commands

| Intent | CLI | Type |
|--------|-----|------|
| Buy TOKEN with USDC | `minara swap -s buy -t 'TOKEN' -a 'AMT'` | fund-moving |
| Sell TOKEN to USDC | `minara swap -s sell -t 'TOKEN' -a 'AMT'` | fund-moving |
| Sell entire balance | `minara swap -s sell -t 'TOKEN' -a all` | fund-moving |
| Swap IN → OUT | see parsing rules below | fund-moving |
| Simulate first | add `--dry-run` | read-only |

> **When user omits amount on sell** (e.g. "sell my ETH"): default to `-a all` to avoid CLI interactive stall. Always confirm the "sell all" amount with the user via structured choices before executing.

## `minara swap`

**Options:**
- `-s, --side <buy|sell>` — buy = spend USDC, sell = sell token for USDC
- `-t, --token 'TOKEN'` — token contract address, ticker symbol, or `$TICKER`
- `-c, --chain 'CHAIN'` — explicit blockchain selection (ethereum, base, solana, etc.)
- `-a, --amount 'AMT'` — USD amount (buy) or token amount (sell); `all` to sell entire balance
- `-y, --yes` — skip confirmation; ⚠️ agents never pass this (see SKILL.md *Banned behaviors*)
- `--dry-run` — simulate without executing
- `--max-slippage <percent>`, `--max-price-impact <percent>` — CLI 0.5.2+: the swap is refused when
  the quote is above these limits (default 10% each). Never pass them on your own (see *Quote limits*).

### Token resolution

`-t` accepts, always single-quoted: ticker (`'ETH'`, `'SOL'`), dollar-prefixed (`'$BONK'`), contract address (`'0xAbC...'`), or name (`'ethereum'`). CLI resolves to chain + address via `lookupToken()`.

**Wrapped token check:** If the user requests a token that does not exist natively on the specified chain, clarify before proceeding. Common cases:
- "buy BTC on Ethereum" → BTC does not exist on Ethereum, suggest WBTC
- "buy ETH on Solana" → ETH does not exist on Solana, suggest wrapped ETH
Do NOT silently proceed with a native ticker on a chain where it doesn't exist.

### Chain resolution

Chain is derived from token lookup. If token exists on multiple chains, CLI shows a picker sorted by gas cost. CLI 0.5.2+ requires an exact symbol for `'$TICKER'` and errors instead of guessing; CLI 0.5.4+ also lists tokens with a small or unknown market cap last and labels them **possible lookalike**. Never pick a lookalike-labelled entry, and never pick a candidate the user did not identify by chain and contract address. If CLI 0.5.5+ stops with `… may be a lookalike token … Pass the contract address`, ask the user for the contract address; never look one up and pass it yourself. **Important:** When presenting the confirmation prompt to the user, always include the resolved chain name. If the chain is ambiguous and CLI needs user input, resolve it BEFORE showing the confirmation — never show "Auto-detected" as chain.

### Buy example

```
$ minara swap -s buy -t '$BONK' -a '50'
🔒 Transaction confirmation required.
  BUY swap · 50 USD · solana
  Token: BONK (DezX...abc) · Chain: solana
? Confirm this transaction? (y/N) y
[Touch ID]
✔ Swap submitted! Transaction ID: tx_xyz...
```

### Sell example

```
$ minara swap -s sell -t 'ETH' -a '0.5'
ℹ Available balance: 1.5 ETH
🔒 Transaction confirmation required.
  SELL swap · 0.5 tokens · ethereum
? Confirm this transaction? (y/N) y
✔ Swap submitted!
```

### Sell all

```
$ minara swap -s sell -t '$BONK' -a all
ℹ Selling all: 1000000 BONK
```

If amount exceeds balance, CLI auto-caps to max.

### Quote limits (CLI 0.5.2+)

Before the confirmation prompt the CLI fetches a quote and prints the expected output, fees,
slippage tolerance and price impact. It refuses the swap when the slippage tolerance or price
impact is above 10% (`Swap not sent: quoted slippage tolerance … is above the 10% limit`).

- Treat the refusal as the answer: tell the user the quoted numbers. Do not retry, split the order
  or switch to another route to get around it.
- Pass `--max-slippage` / `--max-price-impact` only when the user, after seeing those numbers,
  explicitly asks for a higher limit. Put the new limit in your confirmation summary.
- If the quoted output, fees or price impact differ clearly from what you showed the user, stop
  and show the new numbers before answering the CLI prompt.

### Dry-run

```
$ minara swap -s buy -t 'SOL' -a '100' --dry-run
ℹ Simulating swap (dry-run)…
  estimatedOutput: 4.0123 · priceImpact: 0.02% · route: Jupiter · gasFee: $0.001
```

No confirmation needed.

### Swap parsing (any-to-any)

When user says "swap AMT IN to OUT":
- If IN is a stablecoin (USDC/USDT) and OUT is not → **buy**: `swap -s buy -t 'OUT' -a 'AMT'`
- Otherwise → **sell**: `swap -s sell -t 'IN' -a 'AMT'`

**Errors:**
- `Unable to determine chain for token` → token not found or ambiguous
- `Swap failed` → insufficient balance, slippage, or API error
- `Swap not sent: …` → the quote was above a limit or could not be fetched; report it (see *Quote limits*)
- `No token with the exact symbol $X was found` → ask the user for the contract address
- `Could not determine balance` → balance lookup failed when selling all
