#!/usr/bin/env bash
# Checks that the command templates in the skill docs pass every value the
# agent fills in as one single-quoted shell argument.
#
# A command is inline code that starts with `minara` or a minara subcommand
# (`swap -s buy -t 'TOKEN' -a 'AMT'`), inline code that starts with a flag
# (`-s 'SYM' -l 'N'`), or a `minara …` / `$ minara …` line in a code block.
# The check fails when, in such a command:
#   - the value after a flag that takes one (-t, -a, -c, --to, --wallet, …) is
#     not single-quoted, unless it is a fixed keyword (buy, sell, long, short,
#     all, limit, market, tokens, stocks, above, below, cross, isolated, or
#     a choice of them such as buy|sell);
#   - the keyword of `discover search`, the ID of `limit-order cancel`, or the
#     text of `ask`, `research` or `chat` is not single-quoted;
#   - any argument is double-quoted.
# Lines marked ✗ are documented counter-examples and are skipped.
#
# Usage: scripts/lint-skill-docs.sh [DIR]   (default: skills/minara)
set -euo pipefail

root="${1:-skills/minara}"
if [[ ! -d "$root" ]]; then
  echo "FAIL: $root is not a directory" >&2
  exit 2
fi

# read, not $(cat <<…): bash 3.2 (macOS) misparses quotes in a here-document
# inside a command substitution.
read -r -d '' program <<'AWK' || true
BEGIN {
  n = split("-t --token -a --amount -c --chain --to -s --side --symbol -S -z --size -p --price -l --leverage -m --margin -w --wallet -n --name --count -d --days -T --type --condition --expiry -e --email --history", f, " ")
  for (i = 1; i <= n; i++) takes_value[f[i]] = 1
  n = split("buy sell long short all limit market tokens stocks above below cross isolated", f, " ")
  for (i = 1; i <= n; i++) keyword[f[i]] = 1
  n = split("swap transfer send withdraw deposit receive discover limit-order lo perps ask research chat login logout account assets balance premium", f, " ")
  for (i = 1; i <= n; i++) command[f[i]] = 1
  n = split("discover perps limit-order lo deposit receive premium assets", f, " ")
  for (i = 1; i <= n; i++) has_subcommand[f[i]] = 1
}

FNR == 1 { fence = 0 }
/^[[:space:]]*```/ { fence = !fence; next }
index($0, "✗") { next }
{
  if (fence) {
    line = $0
    sub(/^[[:space:]]*/, "", line)
    sub(/^\$[[:space:]]+/, "", line)
    if (line ~ /^minara[[:space:]]/) check(line)
    next
  }
  parts = split($0, part, "`")
  for (p = 2; p <= parts; p += 2) check(part[p])
}

# Splits s into words like a shell would, keeping quotes; stops at an unquoted
# comment. Fills W[1..n] and returns n.
function words(s,    n, i, ch, w, inside_single, inside_double, started) {
  n = 0; w = ""; inside_single = 0; inside_double = 0; started = 0
  for (i = 1; i <= length(s); i++) {
    ch = substr(s, i, 1)
    if (inside_single) { w = w ch; if (ch == "'") inside_single = 0; continue }
    if (inside_double) {
      w = w ch
      if (ch == "\\") { i++; w = w substr(s, i, 1) }
      else if (ch == "\"") inside_double = 0
      continue
    }
    if (ch == " " || ch == "\t") { if (started) { W[++n] = w; w = ""; started = 0 } continue }
    if (ch == "#" && !started) break
    started = 1
    w = w ch
    if (ch == "'") inside_single = 1
    else if (ch == "\"") inside_double = 1
    else if (ch == "\\") { i++; w = w substr(s, i, 1) }
  }
  if (started) W[++n] = w
  return n
}

function single_quoted(w) { return substr(w, 1, 1) == "'" }

function fixed_keyword(w,    n, i, alt) {
  gsub(/\\/, "", w)
  sub(/\]$/, "", w)
  if (w ~ /^<.*>$/) w = substr(w, 2, length(w) - 2)
  n = split(w, alt, "|")
  if (n == 0) return 0
  for (i = 1; i <= n; i++) if (!(alt[i] in keyword)) return 0
  return 1
}

function report(what, w) {
  printf "%s:%d: %s: %s\n", FILENAME, FNR, what, w
}

function check(s,    n, i, w, flag, cmd, subcommand, positional) {
  n = words(s)
  if (n == 0) return
  i = 1; cmd = ""; subcommand = ""
  if (W[1] == "minara") i = 2
  else if (!(W[1] in command) && substr(W[1], 1, 1) != "-") return
  if (substr(W[i], 1, 1) != "-") {
    if (i > n || !(W[i] in command)) return
    cmd = W[i++]
    if ((cmd in has_subcommand) && i <= n && W[i] ~ /^[a-z][a-z-]*$/) subcommand = W[i++]
  }
  positional = (cmd == "discover" && subcommand == "search") \
    || ((cmd == "limit-order" || cmd == "lo") && subcommand == "cancel") \
    || cmd == "ask" || cmd == "research" || cmd == "chat"
  for (; i <= n; i++) {
    w = W[i]
    if (substr(w, 1, 1) == "\"") { report("use single quotes, not double quotes", w); continue }
    flag = w
    sub(/^\[/, "", flag)
    sub(/\]$/, "", flag)
    if (flag in takes_value) {
      if (i == n) continue
      w = W[++i]
      if (substr(w, 1, 1) == "\"") report("use single quotes, not double quotes", w)
      else if (!single_quoted(w) && !fixed_keyword(w)) report("value after " flag " must be single-quoted", w)
      continue
    }
    if (substr(flag, 1, 1) == "-") continue
    if (positional && !single_quoted(w)) report("argument must be single-quoted", w)
  }
}
AWK

files=()
while IFS= read -r file; do
  files+=("$file")
done < <(find "$root" -type f -name '*.md' | LC_ALL=C sort)
if [[ ${#files[@]} -eq 0 ]]; then
  echo "FAIL: no .md files under $root" >&2
  exit 2
fi

hits="$(awk "$program" "${files[@]}")"
if [[ -n "$hits" ]]; then
  echo "FAIL: values in minara command templates must be single-quoted ('…', with each ' inside written as '\\''):" >&2
  printf '%s\n' "$hits" >&2
  exit 1
fi
echo "OK: every minara command template in $root single-quotes the values it takes"
