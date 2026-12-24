# Perps Positions / Close / Cancel / Leverage / Trades

> Execute commands yourself. Use `pty: true` for interactive commands.
>
> Single-quote every value you fill in, as the templates below do, and write any `'` inside it as `'\''` (see SKILL.md → *Execution notes* → *Shell quoting*).
>
> **`perps leverage` is fund-moving** — changing leverage directly affects position risk and liquidation price. Present a confirmation summary (asset, current leverage → new leverage, margin mode, Hyperliquid) and STOP. Wait for user's explicit reply before executing.

## ⚠ CRITICAL — Non-interactive mode FIRST (anti-loop)

**ALWAYS prefer non-interactive flags** to avoid interactive picker prompts that can hang and cause retry loops.

| Command | Non-interactive flags | NEVER run bare |
|---------|----------------------|----------------|
| `perps close` | `--all` or `--symbol 'SYM'` | `perps close` (no flags) |
| `perps cancel` | First run `perps positions` to identify the order, then use picker with pty | `perps cancel` blindly |
| `perps leverage` | `-s 'SYM' -l 'N'` plus `--margin` on CLI 0.5.1+ — see section below | — |

**Anti-loop rules:**
1. If a command hangs (no new output for 15 seconds) on an interactive prompt, **STOP — do NOT retry**. Kill the process and report to the user.
2. **Max 1 retry** for any single command. If it fails twice, stop and report.
3. Before running any perps manage command, decide which flags to use. Never run a bare interactive command hoping it will work.

## Commands

| Intent | CLI | Type |
|--------|-----|------|
| View positions | `minara perps positions` | read-only |
| Close position(s) | `minara perps close --all` or `--symbol 'SYM'` | fund-moving |
| Cancel open order(s) | `minara perps cancel` (pty) | fund-moving |
| Set leverage | `minara perps leverage -s 'SYM' -l 'N' [--margin 'MODE']` | risk-changing — confirm first |
| Trade fill history | `minara perps trades` | read-only |

All accept `-w, --wallet 'NAME'` to target a specific sub-wallet.

## `minara perps positions`

**Alias:** `minara perps pos`

```
Wallet: Default
  Equity: $2,000.00 · Unrealized PnL: +$75.00 · Margin Used: $500.00

Open Positions (2):
  Symbol  Side   Size   Entry      Mark       PnL       Leverage
  BTC     LONG   0.01   $65,000    $66,500    +$15.00   10x
  ETH     SHORT  0.5    $3,300     $3,200     +$50.00   5x
```

## `minara perps close`

**Options:** `-a, --all` (close ALL), `-s, --symbol 'SYM'` (close by symbol), `-y, --yes` (agents never pass this (see SKILL.md *Banned behaviors*)), `-w, --wallet`

### Agent execution flow (MUST follow)

1. **Run `minara perps positions`** first to see open positions.
2. **Determine intent** from the user's request:
   - "close all" / "close everything" → use `--all`
   - "close BTC" / "close my ETH position" → use `--symbol 'SYM'`
   - Ambiguous → ask the user which position to close. **Do NOT run bare `perps close`.**
3. Execute with the chosen flags.

| Usage | Effect |
|-------|--------|
| `perps close --all` | Close all positions at market |
| `perps close --symbol 'BTC'` | Close all BTC positions |
| ~~`perps close`~~ | ⛔ **DO NOT USE** — enters interactive picker, causes hang in Claude Code |

Confirm + Touch ID before execution.

```
$ minara perps close --all
Close ALL Positions: 2 positions
🔒 Transaction confirmation required.
? Confirm? (y/N) y
[Touch ID]
✔ Closed 2 position(s)
```

Closes are immediate-or-cancel market orders (CLI 0.5.2+). A position that did not fill, or only
partly filled, is listed under `Failed to close` and the command exits with code 1. Tell the user
exactly which positions are still open; never re-run the close without a new confirmation.

**Autopilot (CLI 0.5.4+):** `perps close` (including `--all`) is refused while autopilot is ON for
the wallet, like manual orders. Offer to turn autopilot off first (its own confirmation), use
another wallet, or cancel.

**Errors:** `No open positions to close`; `Failed to close N position(s)` lists each one; autopilot
active (see above). If the session expires mid-way and the CLI signs in again, CLI 0.5.4+ sends no
further closes (`You signed in again during this command…`): check `perps positions` and ask the
user before running it again.

## `minara perps cancel`

Cancel an open perps order. Interactive picker if no specific order.

**Options:** `-y, --yes` (agents never pass this (see SKILL.md *Banned behaviors*)), `-w, --wallet`

### Agent execution flow (MUST follow)

This command **always** uses an interactive picker. To avoid hanging:

1. **First**, run `minara perps positions` to list open orders and identify which one to cancel.
2. Tell the user which open orders exist and ask which one to cancel (use structured choices).
3. Run `minara perps cancel` with `pty: true`.
4. When the picker appears, select the matching order.
5. **If the command hangs** (no output for 15s), kill it immediately. Do NOT retry. Report to the user.

```
? Select order to cancel: ETH BUY 0.5 @ $3,000 oid:12345
🔒 Transaction confirmation required.
? Are you sure you want to proceed? (y/N) y
[Touch ID]
✔ Order cancelled
```

CLI 0.5.2+ treats a cancel like a transaction (confirmation and Touch ID) and warns when the order
is reduce-only or a TP/SL trigger protecting a position. If you see that warning, the order is a
stop-loss or take-profit: tell the user the position will be unprotected and get their explicit
confirmation of that.

**Errors:** `No open orders to cancel`, `Could not find your perps wallet address`

## `minara perps leverage`

**Options:** `-s, --symbol 'SYM'`, `-l, --leverage 'N'`, `-w, --wallet 'NAME'`; CLI 0.5.1+
also has `-m, --margin <cross|isolated>` and `-y` (agents never pass `-y`).

CLI 0.5.4+ refuses a leverage change while autopilot is ON for the wallet, since the AI's
positions use that leverage too. Offer to turn autopilot off first, or cancel.

⚠ **CLI 0.4.7 shows no confirmation and no Touch ID for this command**, and `-s` + `-l` applies at
once with cross margin. CLI 0.5.1+ shows a transaction confirmation. Either way, your confirmation
comes first.

Run `minara perps leverage --help` once to see whether `--margin` is available:

| Installed CLI | Cross | Isolated |
|---------------|-------|----------|
| `--margin` listed | `-s 'SYM' -l 'N' --margin cross` | `-s 'SYM' -l 'N' --margin isolated` |
| no `--margin` (0.4.7) | `-s 'SYM' -l 'N'` | `-s 'SYM'` with `pty: true`; enter `N` at the leverage prompt, select **Isolated** |

Always pass `--margin` when it exists, so the mode never depends on a default.

### Agent execution flow (MUST follow)

1. Get asset, leverage and margin mode (cross or isolated) from the user. Never assume cross.
2. Run `minara perps positions` (with `--wallet` if the user named one) to find the current
   leverage and any open position on that asset.
3. Present the confirmation summary — wallet, asset, current → new leverage, margin mode, and the
   risk (higher leverage moves the liquidation price closer; an open position is affected at
   once) — and STOP until the user replies.
4. After the user confirms, run the command from the table above (add `--wallet 'NAME'` if needed).
   If the CLI shows its own confirmation, answer it as described in `SKILL.md` step 4.
5. Check the result line (`Leverage set to Nx (cross|isolated) for SYM on WALLET`) against the
   approved values and tell the user right away if anything differs.
6. If a prompt hangs (no output for 15s), kill the process. Do not retry. Report to the user.

```
$ minara perps leverage -s 'ETH' -l '20' --wallet 'Default'
✔ Leverage set to 20x (cross) for ETH on Default
```

## `minara perps trades`

**Options:** `-n, --count 'N'` (default 20), `-d, --days 'DAYS'` (default 7), `-w, --wallet`

```
Trade Fills (last 30d — 45 fills):
  Realized PnL: +$234.56 · Total Fees: $12.34 · Win Rate: 8/12 (66.7%)
```

Read-only.
