#!/usr/bin/env bash
# Minara version check — run once per session before first user request.
# Outputs: UP_TO_DATE | SNOOZED | UPGRADE cli:X->Y [skill:X->Y]
#
# This script is a pure detector. It does NOT prompt the user interactively.
# The calling agent (see SKILL.md Preamble) is responsible for presenting
# upgrade options and executing upgrades based on this output.
#
# Snooze: write a future Unix timestamp to ~/.minara/.update-snooze
#   e.g. echo "$(( $(date +%s) + 604800 ))" > ~/.minara/.update-snooze  (1 week)
# Cache reset after upgrade: rm -f ~/.minara/.last-update-check
set -euo pipefail

CHECK_FILE="$HOME/.minara/.last-update-check"
SNOOZE_FILE="$HOME/.minara/.update-snooze"
mkdir -p "$HOME/.minara"

# Everything this script prints goes into the agent's context, so it only ever
# prints one of the fixed result forms above. Cached results are checked against
# the same pattern before use; anything else is discarded and recomputed.
VER_RE='[0-9]+(\.[0-9]+){0,2}'
RESULT_RE="^(UP_TO_DATE|UPGRADE( cli:$VER_RE->$VER_RE)?( skill:$VER_RE->$VER_RE)?)$"

# 1. Honor snooze (agent writes this file with a future Unix timestamp)
if [ -f "$SNOOZE_FILE" ]; then
  SNOOZE_UNTIL=$(head -c 32 "$SNOOZE_FILE" 2>/dev/null | tr -d '[:space:]' || true)
  case "$SNOOZE_UNTIL" in
    "" | *[!0-9]*) SNOOZE_UNTIL=0 ;;
  esac
  [ "$(date +%s)" -lt "$SNOOZE_UNTIL" ] && echo "SNOOZED" && exit 0
  rm -f "$SNOOZE_FILE"
fi

# 2. Honor 24h cache
if [ -f "$CHECK_FILE" ]; then
  STALE=$(find "$CHECK_FILE" -mmin +1440 2>/dev/null || true)
  CACHED=$(head -n 1 "$CHECK_FILE" 2>/dev/null | head -c 200 || true)
  if [ -z "$STALE" ] && printf '%s\n' "$CACHED" | grep -Eq "$RESULT_RE"; then
    printf '%s\n' "$CACHED"
    exit 0
  fi
fi

# 3. Semver compare: returns 0 if $1 < $2
_semver_lt() {
  local IFS=. i a b
  read -r -a a <<< "$1"
  read -r -a b <<< "$2"
  for ((i=0;i<3;i++)); do
    local av="${a[i]:-0}" bv="${b[i]:-0}"
    av="${av%%[^0-9]*}"; bv="${bv%%[^0-9]*}"
    ((av < bv)) && return 0
    ((av > bv)) && return 1
  done
  return 1
}

# 4. Gather versions. Remote values are printed into the agent's context, so
#    accept only plain version numbers (digits and dots).
_version_or_empty() {
  case "$1" in
    "" | *[!0-9.]*) echo "" ;;
    *) echo "$1" ;;
  esac
}
CLI_LOCAL=$(minara --version 2>/dev/null | tr -d 'v[:space:]' || echo "0.0.0")
CLI_LOCAL=$(_version_or_empty "$CLI_LOCAL"); CLI_LOCAL="${CLI_LOCAL:-0.0.0}"

# Resolve SKILL_DIR: explicit env > the skill this script belongs to > known install paths
if [ -z "${SKILL_DIR:-}" ]; then
  SCRIPT_SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  if [ -f "$SCRIPT_SKILL_DIR/SKILL.md" ]; then
    SKILL_DIR="$SCRIPT_SKILL_DIR"
  elif [ -f "$HOME/.claude/skills/minara/SKILL.md" ]; then
    SKILL_DIR="$HOME/.claude/skills/minara"
  elif [ -f "$HOME/.openclaw/skills/minara/SKILL.md" ]; then
    SKILL_DIR="$HOME/.openclaw/skills/minara"
  elif [ -f "$HOME/.hermes/skills/minara/SKILL.md" ]; then
    SKILL_DIR="$HOME/.hermes/skills/minara"
  else
    SKILL_DIR="$SCRIPT_SKILL_DIR"
  fi
fi
SKILL_LOCAL=$(grep -m1 '^version:' "$SKILL_DIR/SKILL.md" 2>/dev/null | sed 's/^version:[[:space:]]*["'"'"']*\([^"'"'"']*\).*/\1/' || echo "0.0.0")
SKILL_LOCAL=$(_version_or_empty "$SKILL_LOCAL"); SKILL_LOCAL="${SKILL_LOCAL:-0.0.0}"
# The CLI and skill versions the official installers deliver (both pinned; the
# skill is hash-verified), so "upgrade available" always means the installer can
# actually provide it. A new npm release alone does not trigger an upgrade prompt.
# Only the two version numbers are taken from the download, and only if they are
# plain numbers. The rest of the file is never run or printed, so a tampered
# download can at most change the upgrade prompt, and any upgrade goes through
# the installer's own SHA-256 check of the skill release.
INSTALLER=$(curl -fsSL --proto '=https' --tlsv1.2 -m 5 "https://raw.githubusercontent.com/Minara-AI/minara-skills/main/scripts/claudecode-minara-skill-setup.sh" 2>/dev/null || echo "")
CLI_REMOTE=$(printf '%s\n' "$INSTALLER" | sed -n 's/^MINARA_CLI_VERSION="\([0-9.]*\)"$/\1/p' | head -n 1)
CLI_REMOTE=$(_version_or_empty "$CLI_REMOTE")
SKILL_REMOTE=$(printf '%s\n' "$INSTALLER" | sed -n 's/^MINARA_SKILL_VERSION="\([0-9.]*\)"$/\1/p' | head -n 1)
SKILL_REMOTE=$(_version_or_empty "$SKILL_REMOTE")

# 5. Build result (only flag upgrade when local < remote)
RESULT="UP_TO_DATE"
if [ -n "$CLI_REMOTE" ] && _semver_lt "$CLI_LOCAL" "$CLI_REMOTE"; then
  RESULT="UPGRADE cli:$CLI_LOCAL->$CLI_REMOTE"
fi
if [ -n "$SKILL_REMOTE" ] && _semver_lt "$SKILL_LOCAL" "$SKILL_REMOTE"; then
  RESULT="${RESULT/UP_TO_DATE/UPGRADE}"
  RESULT="$RESULT skill:$SKILL_LOCAL->$SKILL_REMOTE"
fi

printf '%s\n' "$RESULT" | grep -Eq "$RESULT_RE" || RESULT="UP_TO_DATE"
printf '%s\n' "$RESULT" > "$CHECK_FILE"
printf '%s\n' "$RESULT"
