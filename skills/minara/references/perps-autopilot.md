# Perps Autopilot / AI Analysis

> Execute commands yourself. Use `pty: true` — fully interactive dashboards.
>
> Single-quote every value you fill in, as the templates below do, and write any `'` inside it as `'\''` (see SKILL.md → *Execution notes* → *Shell quoting*).

## ⚠ CRITICAL — Interactive commands (anti-loop)

Both commands below are **fully interactive** (multi-step prompts). To prevent hang/retry loops:

1. **Collect all inputs from user first** before running the command.
2. Run with `pty: true` and feed answers sequentially.
3. **If the command hangs** (no new output for 15s), kill it immediately. Do NOT retry. Report to user.
4. **Max 1 retry** — after 2 failures, stop and report.

## Commands

| Intent | CLI | Type |
|--------|-----|------|
| Autopilot dashboard | `minara perps autopilot` | risk-changing — confirm each change |
| AI long/short analysis | `minara perps ask` | read-only (+ optional order) |

Both accept `-w, --wallet 'NAME'`.

## `minara perps autopilot`

**Alias:** `minara perps ap`

Per-wallet, multi-strategy AI trading. Interactive dashboard.

**Flow:** Pick wallet → view strategy dashboard → choose action

```
$ minara perps autopilot --wallet 'Default'

Autopilot Dashboard — Default wallet

  Strategy       Status    Symbols         Pattern
  Alpha Trend    ● ACTIVE  BTC/ETH         P2
  Mean Rev       ○ OFF     SOL/ETH         P1

Performance (last 7d):
  Strategy       PnL         Win Rate  Trades
  Alpha Trend    +$234.00    67%       45
  Mean Rev       +$89.00     58%       22

? What would you like to do?
  Enable Mean Rev / Disable Alpha Trend / Edit config / Create new / Back
```

**Actions:** Enable/Disable strategy, Edit config (symbols, pattern, params), Create new strategy, View performance.

### Autopilot changes need confirmation (CRITICAL)

Turning a strategy ON lets the AI open and close real positions with that wallet's funds. CLI
0.4.7 does **not** ask for confirmation when a strategy is turned on, created, or has its symbols
or config updated (only turning it off is confirmed); CLI 0.5.1 and later ask for all of them. Treat every
change as fund-moving either way:

1. Before opening the dashboard, get from the user exactly what to do: wallet, strategy, action,
   and the new symbols or config if any.
2. Run `minara perps wallets` and present a confirmation summary: wallet, its equity and open
   positions, strategy name, action, symbols and config after the change, and the line "The AI
   will trade this wallet's funds automatically until autopilot is turned off." STOP until the user
   replies.
3. After the user confirms, run `minara perps autopilot --wallet 'NAME'` with `pty: true`:
   - select the approved strategy, checking that the name and ID shown match;
   - perform only the approved action, entering only the approved values;
   - if the CLI asks for confirmation, answer it as described in `SKILL.md` step 4;
   - choose **Back** to leave the dashboard.
4. If the dashboard shows a different wallet or strategy than approved, or asks for anything you
   did not agree with the user, choose **Back** and ask the user.
5. One confirmation covers one action. Do not chain other dashboard actions in the same run.

Viewing the dashboard, performance or trading records needs no confirmation.

**Critical rule:** When autopilot is ON for a wallet, `minara perps order --wallet 'NAME'` is **blocked** for that wallet. CLI 0.5.4+ also blocks `perps close` (including `--all`) and `perps leverage` on it, and refuses all three when it cannot read the autopilot status. Other wallets without autopilot can still trade manually. Agent must check and inform user.

## `minara perps ask`

AI-powered long/short analysis with optional quick order. **Different from top-level `minara ask`** (which is general AI chat).

Blocked if autopilot ON for the selected wallet.

The margin and leverage asked for here only feed the analysis. **Always answer `N` to
`Place this order now?`.** If the user wants the trade, run the normal `perps order` confirmation
flow in a later message.

**Flow:** Select asset → analysis style → margin → leverage → AI analysis → optional quick order

```
$ minara perps ask --wallet 'Bot-1'

? Asset to analyze: BTC
? Analysis style: Day Trading (hours–day)
? Margin in USD: 1000
? Leverage: 10

AI Analysis — BTC (day-trading):
  recommendation: Long · entryPrice: $65,200 · confidence: 72%
  reasoning: Bullish divergence on RSI...

Quick Order:
  🟢 LONG BTC | Entry ~$65,200 | Size 0.1534 | 10x
? Place this order now? (y/N)
```

**Errors:** `Analysis failed` → AI service unavailable.
