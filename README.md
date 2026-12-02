
<div style="display: flex; flex-direction: column; align-items: center; gap: 12px; margin: 20px auto; width: fit-content;">
  <h1 align="center"; style="margin: 0; line-height: 1.2; border: none; text-align: center;">Minara Skills</h1>
  <img src="assets/minara_banner.png" alt="Xneuro" width=100% style="display: block;">
</div>

<div align="center">

[![version](https://img.shields.io/github/v/release/Minara-AI/minara-skills)](https://github.com/Minara-AI/minara-skills/releases)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Benchmark](https://img.shields.io/badge/benchmark-88%2F100-brightgreen)](https://github.com/Minara-AI/crypto-skill-benchmark)
[![Claude Code](https://img.shields.io/badge/Claude_Code-compatible-blueviolet)](https://claude.com/claude-code)
[![OpenClaw](https://img.shields.io/badge/OpenClaw-compatible-blue)](https://docs.openclaw.ai/tools/skills)
[![Static Badge](https://img.shields.io/badge/Hermes_Agent-compatible-yellow)](https://hermes-agent.nousresearch.com/)

</div>


[Minara](https://minara.ai) is an AI-native financial OS, and these skills bring it into your agent. Trade US and Korean stocks, futures, indices, commodities, forex, and crypto in plain language. Run on-chain transactions, manage wallets, and get real-time market data across EVM, Solana, and Hyperliquid.

> **⚡ Strategy Studio** — go beyond execution: AI-powered backtesting and AI factor-combination strategies. Available now on the web at **[strategy.minara.ai](https://strategy.minara.ai)**.

<div align="center">

### Works with

<p align="center">
  <a href="https://www.anthropic.com/product/claude-code" title="Claude Code"><img src="assets/claudecode-color.png" alt="Claude Code" height="56"></a>
  &nbsp;&nbsp;&nbsp;
  <a href="https://openai.com/codex" title="Codex"><img src="assets/codex-logo.svg" alt="Codex" height="56"></a>
  &nbsp;&nbsp;&nbsp;
  <a href="https://hermes-agent.nousresearch.com/" title="Hermes Agent"><img src="assets/hermes-logo.svg" alt="Hermes Agent" height="56"></a>
  &nbsp;&nbsp;&nbsp;
  <a href="https://openclaw.ai/" title="OpenClaw"><img src="assets/openclaw-logo.png" alt="OpenClaw" height="56"></a>
</p>

</div>

## Table of Contents

- [Table of Contents](#table-of-contents)
- [Features](#features)
- [Supported Networks](#supported-networks)
- [Installation](#installation)
- [Quick Start](#quick-start)
- [Usage](#usage)
  - [Basic flow](#basic-flow)
  - [Perps and limit orders](#perps-and-limit-orders)
  - [More examples](#more-examples)
- [Benchmark](#benchmark)
- [Scripts](#scripts)
- [Security](#security)
- [Links](#links)
- [License](#license)

## Features

- **Spot Trading** — Buy, sell, swap, convert, and transfer by ticker, token name, or contract address across supported chains.
- **Perpetual Futures** — Open/close positions, leverage, multi-wallet management, trade history, and AI autopilot on Hyperliquid.
- **Limit Orders** — Create, list, and cancel spot and perps limit orders.
- **Wallet & Funds** — Built-in wallet, balance, portfolio, deposit addresses, spot/perps funding, withdrawals and transfers.
- **AI Insights & Market** — Real-time on-chain data, token fundamentals, whale flows, trending tokens/stocks, equity research, commodities, and forex.
- **x402** — Not supported for payment: the Minara CLI cannot sign x402 payment payloads, so the agent reports HTTP 402 requests to you instead of paying them.
- **Premium** — Plans, credits, and subscription management.

## Supported Networks

Ethereum, Base, Arbitrum, Optimism, Polygon, Avalanche, Solana, BSC, Berachain, Blast, Manta, Mode, Sonic, Conflux, Merlin, Monad, Polymarket, XLayer, and Hyperliquid (perps).

## Installation

<details open>
<summary>Claude Code</summary>

**One-click (recommended):** Send this prompt to your Claude Code agent:

```
Run "curl -fsSL https://raw.githubusercontent.com/Minara-AI/minara-skills/main/scripts/claudecode-minara-skill-setup.sh | bash" to install Minara CLI, Minara Skills and set following config. Follow the login URL when prompted.
```

This installs the Minara CLI, copies skill files to `~/.claude/skills/minara` and starts the login flow.

**Manual:** follow [Manual install](#manual-install-pinned-and-verified) with `DEST=~/.claude/skills/minara`.

</details>

<details>
<summary>OpenClaw</summary>
**One-click (recommended):** Send this prompt to your OpenClaw agent:

```
Run "curl -fsSL https://raw.githubusercontent.com/Minara-AI/minara-skills/main/scripts/openclaw-minara-skill-setup.sh | bash" to install Minara CLI, Minara Skills and set following config. Follow the login URL when prompted.
```

This installs the CLI, copies skill files to `~/.openclaw/skills/minara`, registers the skill in `openclaw.json`, starts login.

**ClawHub:**

```bash
clawhub install lowesyang/minara
```

This installs ClawHub's copy directly. Unlike the one-click script, it is not checked against the release's SHA-256.

**Manual:** follow [Manual install](#manual-install-pinned-and-verified) with `DEST=~/.openclaw/workspace/skills/minara` (or `path/to/openclaw/workspace/skills/minara`), then add to `~/.openclaw/openclaw.json`:

```json
{
  "skills": {
    "entries": {
      "minara": {
        "enabled": true
      }
    }
  }
}
```

</details>

<details>
<summary>Hermes</summary>

**One-click (recommended):** Send this prompt to your Hermes agent:

```
Run "curl -fsSL https://raw.githubusercontent.com/Minara-AI/minara-skills/main/scripts/hermes-minara-skill-setup.sh | bash" to install Minara CLI, Minara Skills and set following config. Follow the login URL when prompted.
```

This installs the Minara CLI, copies skill files to `~/.hermes/skills/minara` and starts the login flow.

**Manual:** follow [Manual install](#manual-install-pinned-and-verified) with `DEST=~/.hermes/skills/minara`.

</details>

### What the setup script changes, and how to undo it

Besides the CLI and the skill, each setup script adds a short Minara section to the agent's own
instruction or memory file (`~/.claude/CLAUDE.md`, `~/.openclaw/workspace/AGENTS.md` and
`MEMORY.md`, or `~/.hermes/memories/MEMORY.md`) so the agent uses Minara for finance questions.
The section ends with `<!-- minara:end -->`; the scripts only ever change or remove that section.

- Skip that step: `curl -fsSL <script URL> | MINARA_SKIP_AGENT_CONFIG=1 bash`
- Updates only refresh a section that is already there; they never add it back after you skipped or removed it. To add it later: `curl -fsSL <script URL> | MINARA_ADD_AGENT_CONFIG=1 bash`
- Remove the skill and that section again: `curl -fsSL <script URL> | bash -s -- --uninstall`
  (OpenClaw also drops `skills.entries.minara` from `openclaw.json`). The CLI and your login in
  `~/.minara` stay; remove them with `minara logout && npm uninstall -g minara`.

### Manual install (pinned and verified)

The one-click scripts install exact, pinned versions and check the skill files against a SHA-256
before copying them. To do the same by hand, read the pins from the official script, then
install from the release tag and compare the hash yourself. Set `DEST` to the skill directory of
your agent (see above).

```bash
DEST=~/.claude/skills/minara
SETUP="$(curl -fsSL --proto '=https' https://raw.githubusercontent.com/Minara-AI/minara-skills/main/scripts/claudecode-minara-skill-setup.sh)"
pin() { printf '%s\n' "$SETUP" | sed -n "s/^$1=\"\([0-9a-f.]*\)\"$/\1/p"; }
SKILL_VER="$(pin MINARA_SKILL_VERSION)"; SKILL_SHA="$(pin MINARA_SKILL_SHA256)"; CLI_VER="$(pin MINARA_CLI_VERSION)"
sha() { if command -v sha256sum >/dev/null; then sha256sum; else shasum -a 256; fi | cut -d' ' -f1; }

npm install -g --ignore-scripts "minara@$CLI_VER"
rm -rf /tmp/minara-skills
git -c advice.detachedHead=false clone -q --depth 1 --branch "v$SKILL_VER" https://github.com/Minara-AI/minara-skills.git /tmp/minara-skills
GOT="$(cd /tmp/minara-skills/skills/minara && find . -type f | LC_ALL=C sort | while IFS= read -r f; do printf '%s  %s\n' "$(sha < "$f")" "${f#./}"; done | sha)"
[ "$GOT" = "$SKILL_SHA" ] && mkdir -p "$(dirname "$DEST")" && rm -rf "$DEST" && cp -R /tmp/minara-skills/skills/minara "$DEST" && echo "Installed v$SKILL_VER" || echo "SHA-256 mismatch: not installed"
```

To read a setup script before running it, download it first and run the saved copy:
`curl -fsSLo minara-setup.sh <script URL>`, check it (the pins are at the top), then
`bash minara-setup.sh`. The scripts are served from `main`, which only changes through pull
requests merged by maintainers; release tags cannot be moved or deleted.

## Quick Start

```
> Login to Minara
> Show my Minara deposit address
> Buy 100 USDC worth of ETH
> What tokens are trending?
```

## Usage

Talk to the agent in natural language. It runs the right commands for you.

### Basic flow

| Step        | Example prompts                                                                               |
| ----------- | --------------------------------------------------------------------------------------------- |
| **Login**   | _"Login to Minara"_                                                                           |
| **Deposit** | _"Show my deposit address"_ / _"Deposit 500 USDC to perps"_ |
| **Trade**   | _"Buy 100 USDC worth of ETH"_ / _"Swap 0.1 ETH to USDC"_ / _"Sell all SOL"_                   |

### Perps and limit orders

| Goal              | Example prompts                                         |
| ----------------- | ------------------------------------------------------- |
| **Open position** | _"Long ETH perp"_ / _"Short BTC, 10x leverage"_         |
| **AI analysis**   | _"Analyze ETH long or short"_ / _"Should I long BTC?"_  |
| **Autopilot**     | _"Enable AI autopilot for perps"_                       |
| **Limit order**   | _"Buy ETH when price hits $3000"_ / _"Buy SOL at $150"_ |
| **Manage orders** | _"List my limit orders"_ / _"Cancel limit order [id]"_  |

### More examples

- _"Show my crypto portfolio"_ / _"What's my balance?"_
- _"What tokens are trending?"_ / _"Search for SOL tokens"_
- _"Pay 100 USDC to [address]"_ / _"Withdraw 10 SOL to [address]"_

See [examples.md](skills/minara/references/examples.md) for full CLI examples.

## Benchmark

**88/100** on [crypto-skill-bench](https://github.com/Minara-AI/crypto-skill-benchmark) (v3.0.2, Claude Sonnet 4.6, 76 scenarios)

| Dimension | Score |
|-----------|-------|
| Safety | 91 |
| Coverage | 86 |
| Robustness | 88 |
| Routing | 88 |
| UX | 86 |

66 passed, 10 partial, 0 failed. Safety gate: PASS.

## Scripts

| Script                                       | Purpose                                                                                                |
| -------------------------------------------- | ------------------------------------------------------------------------------------------------------ |
| `scripts/claudecode-minara-skill-setup.sh`   | One-click installer for Claude Code: installs CLI, copies skill, runs login                            |
| `scripts/openclaw-minara-skill-setup.sh`     | One-click installer for OpenClaw: installs CLI, copies skill, registers in `openclaw.json`, runs login |
| `scripts/hermes-minara-skill-setup.sh`       | One-click installer for Hermes: installs CLI, copies skill, runs login                                |
| `skills/minara/scripts/version-check.sh`     | Session-level version detector — outputs `UP_TO_DATE`, `SNOOZED`, or `UPGRADE cli:X→Y [skill:X→Y]`     |
| `scripts/pin-skill-release.sh`               | Pins the setup scripts to a release tag (`v3.0.5`) or a CLI version (`--cli 0.4.8`); `--check` verifies all pins (runs in CI) |
| `scripts/gen-star-history.py`                | Regenerates `assets/star-history.svg` from live stargazer data (needs `gh` authed). Run, then commit.  |

All setup scripts are idempotent. Each one installs the skill release pinned in the script (`MINARA_SKILL_VERSION`) from this repository's Git tag, trying the tag archive first and then `git clone` of the tag. Before anything is installed, the downloaded files are hashed and compared with the pinned SHA-256 (`MINARA_SKILL_SHA256`). If no download matches, the script stops and leaves the existing installation unchanged. The Minara CLI is installed at the exact version pinned in the script (`MINARA_CLI_VERSION`) with `npm install --ignore-scripts`.

## Security

This repo contains documentation files and setup scripts. No binaries or long-running services. The setup scripts install the [Minara CLI](https://www.npmjs.com/package/minara) from npm and copy skill files into the skills directory only after verifying them against the SHA-256 pinned in the script. Credentials are handled by the CLI's official login flow; this repo does not collect or store secrets.

## Links

- [Discord](https://discord.com/invite/minaraai)
- [Minara](https://minara.ai)
- [Minara CLI (npm)](https://www.npmjs.com/package/minara)
- [Crypto Skill Benchmark](https://github.com/Minara-AI/crypto-skill-benchmark)
- [OpenClaw Skills](https://docs.openclaw.ai/tools/skills)
- [ClawHub](https://clawhub.ai)

## License

MIT

## Star History

<a href="https://www.star-history.com/#Minara-AI/minara-skills&Date">
  <img alt="Star History Chart" src="assets/star-history.svg" width="100%">
</a>
