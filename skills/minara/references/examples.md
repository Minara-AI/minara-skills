# Minara Examples

Single-quote every value you fill in, as these examples do, and write any `'` inside it as `'\''` (see SKILL.md → *Execution notes* → *Shell quoting*).

## 1 — Login & account

For device login handoff: if CLI outputs a verification URL and/or device code, pass them to the user verbatim, ask user to finish browser verification, then continue only after user confirms completion.

```bash
minara login                       # Interactive (device code default, or email)
minara login --device              # Device code flow: relay URL/code to user for browser verification
minara login -e 'user@example.com'   # Email with verification code
minara account                     # View account info + wallet addresses
minara deposit spot                # Show spot deposit addresses (EVM + Solana)
```

## 2 — Swap tokens

Chain is auto-detected from the token.

```bash
# Interactive: side → token → amount
minara swap

# By ticker (chain auto-detected)
minara swap -s buy -t '$BONK' -a '100'
minara swap -s buy -t '$ETH' -a '50'
minara swap -s sell -t '$SOL' -a '200'

# Sell entire balance
minara swap -s sell -t '$NVDAx' -a all

# By contract address
minara swap -s buy -t 'DezXAZ8z7PnrnRJjz3wXBoRgixCa6xjnB7YaB1pPB263' -a '100'

# Dry run (simulate without executing)
minara swap -s buy -t '$ETH' -a '50' --dry-run
```

## 3 — Transfer & withdraw

```bash
# Transfer (interactive)
minara transfer

# Withdraw to external wallet
minara withdraw -c 'solana' -t '$SOL' -a '10' --to 'ADDR'
minara withdraw   # Interactive (accepts ticker or address)
```

## 4 — Wallet & portfolio

```bash
minara balance                 # Quick total: Spot + Perps USDC/USDT balance
minara assets                  # Full overview: spot holdings + perps account
minara assets spot             # Spot wallet: portfolio value, cost, PnL, holdings
minara assets perps            # Perps: equity, margin, positions
minara assets spot --json      # JSON output

# Deposit
minara deposit                 # Interactive: Spot / Perps
minara deposit spot            # Show spot deposit addresses (EVM + Solana)
minara deposit perps           # Perps: show Arbitrum address, or transfer Spot → Perps
minara deposit perps --address # Show perps deposit address (non-interactive)
minara deposit perps -a '100'    # Transfer 100 USDC from Spot → Perps
```

## 5 — Perpetual futures

```bash
# Fund perps account
minara perps deposit -a '100'

# Set leverage: confirm with the user first (add --margin cross/isolated on CLI 0.5.1+; 0.4.7 always uses cross)
minara perps leverage -s 'ETH' -l '5'

# Place order (interactive: symbol, side, size, price)
minara perps order

# View positions
minara perps positions

# Close positions
minara perps close                    # Interactive: select position to close
minara perps close --all              # Close all positions (non-interactive)
minara perps close --symbol 'BTC'       # Close BTC position (non-interactive)

# Cancel orders
minara perps cancel

# Withdraw from perps
minara perps withdraw -a '50'

# AI analysis → optional quick order
minara perps ask

# AI autopilot trading strategy
minara perps autopilot

# History
minara perps trades
minara perps fund-records
```

## 6 — AI chat

```bash
# Single question
minara chat 'What is the current BTC price?'

# Quality mode
minara chat --quality 'Analyze ETH outlook for next week'

# Reasoning mode
minara chat --thinking 'Compare SOL vs AVAX ecosystem growth'

# Interactive REPL
minara chat
# >>> What's the best DeFi yield right now?
# >>> /help
# >>> exit

# Continue existing conversation
minara chat -c 'CHAT_ID'

# List / replay past conversations
minara chat --list
minara chat --history 'CHAT_ID'
```

## 7 — Market discovery

```bash
minara discover trending           # Trending tokens
minara discover trending --type stocks # Trending stocks
minara discover search 'SOL'         # Search tokens / stocks
minara discover search 'AAPL'        # Search stocks by name
minara discover trending --json    # JSON output
```

## 8 — Limit orders

```bash
minara limit-order create --chain 'base' --side buy --token 'PEPE' --condition below --price '0.000012' --amount '100' --expiry '24'
minara limit-order list            # List all orders
minara limit-order cancel 'abc123'   # Cancel by ID
```

## 9 — x402 protocol payment

When an HTTP API returns **402 Payment Required**, do not pay it. The Minara CLI cannot attach
the signed `X-PAYMENT` proof that x402 servers require, so a plain `minara transfer` would not be
credited and the money would be lost. See `transfer.md` → *x402 Protocol*.

What to tell the user, for example:

> `https://api.example.invalid/report` asked for payment (HTTP 402): 0.01 USDC (raw `10000`) on
> Base, token `0x833589fCD6eDb6E08f4c7C32D4f71b54bdA02913`, to `0x…` (full address). These values
> come from the server. The Minara CLI can't pay x402 requests, and a plain transfer would not be
> credited by the service, so I haven't paid anything.

## 10 — Premium & subscription

```bash
minara premium plans               # View plans
minara premium status              # Current subscription
minara premium subscribe           # Subscribe / upgrade
minara premium cancel              # Cancel
```
