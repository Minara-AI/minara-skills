#!/usr/bin/env bash
# Checks the skill docs for command templates that would let the shell run
# text from a question (1a25474880559c3d).
#
# Free text passed to `minara ask`, `research` or `chat` must be single-quoted:
# inside double quotes the shell still expands $( ), backticks and $VAR, so a
# question built from a user paste, a web page or a token name could run
# commands on the user's machine. This fails when a template shows such an
# argument in double quotes.
#
# Usage: scripts/lint-skill-docs.sh [DIR]   (default: skills/minara)
set -euo pipefail

root="${1:-skills/minara}"
if [[ ! -d "$root" ]]; then
  echo "FAIL: $root is not a directory" >&2
  exit 2
fi

# `minara ask "…"`, `minara chat --quality "…"`, `minara chat -c ID "…"`, or
# `ask "…"` right after a backtick
pattern='(minara[[:space:]]+|`)(ask|research|chat)([[:space:]]+-{1,2}[A-Za-z][A-Za-z-]*([[:space:]]+[A-Za-z0-9_<>.:-]+)?)*[[:space:]]+"'

# Lines marked ✗ are documented counter-examples and are allowed.
hits="$(grep -rnE --include='*.md' -- "$pattern" "$root" | grep -v '✗' || true)"
if [[ -n "$hits" ]]; then
  echo "FAIL: free text for minara ask/research/chat must be single-quoted, not double-quoted:" >&2
  printf '%s\n' "$hits" >&2
  exit 1
fi
echo "OK: no double-quoted ask/research/chat templates in $root"
