#!/usr/bin/env bash
# Pin the one-click setup scripts to a published skill release.
#
# The setup scripts only install the skill release named in MINARA_SKILL_VERSION,
# and only if the downloaded files hash to MINARA_SKILL_SHA256. This script
# computes that hash from the git tag and writes both values into every setup
# script, so the pin always comes from the tagged release itself.
#
# The scripts also pin the Minara CLI version installed from npm
# (MINARA_CLI_VERSION), so a new npm release is not picked up unreviewed.
#
# Usage:
#   scripts/pin-skill-release.sh v3.0.5        # pin all setup scripts to the v3.0.5 tag
#   scripts/pin-skill-release.sh --cli 0.4.8   # pin the CLI version (must be on npm)
#   scripts/pin-skill-release.sh --check       # CI: verify all pins
#
# Run it after the release is published, then open a PR with the result.
# The "Pin installers to new release" and "Pin Minara CLI version" workflows
# do this from the GitHub web UI.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

SETUP_SCRIPTS=(
  scripts/claudecode-minara-skill-setup.sh
  scripts/openclaw-minara-skill-setup.sh
  scripts/hermes-minara-skill-setup.sh
)

# >>> skill-integrity (keep identical in every setup script; checked by --check)
# SHA-256 of stdin, as lowercase hex.
_sha256() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 | awk '{print $1}'
  else
    echo "Error: sha256sum or shasum is required to verify the skill download." >&2
    return 1
  fi
}

# Content hash of a skill directory: SHA-256 over "<file sha256>  <relative path>"
# lines for every file, sorted by path. Archive format, timestamps and the
# download source do not affect it. Fails if the tree holds anything other than
# regular files and directories (for example a symlink).
_skill_tree_digest() {
  local dir="$1" listing
  [[ -d "$dir" ]] || return 1
  if [[ -n "$(find "$dir" ! -type f ! -type d -print -quit)" ]]; then
    echo "Error: $dir contains a symlink or special file." >&2
    return 1
  fi
  listing="$(
    set -o pipefail
    cd "$dir" || exit 1
    find . -type f -print | LC_ALL=C sort | while IFS= read -r f; do
      h="$(_sha256 < "$f")" || exit 1
      [[ -n "$h" ]] || exit 1
      printf '%s  %s\n' "$h" "${f#./}"
    done
  )" || return 1
  [[ -n "$listing" ]] || return 1
  printf '%s\n' "$listing" | _sha256
}
# <<< skill-integrity

# Text of a quoted VAR='...' block in a setup script.
_script_block() {
  sed -n "/^$2='/,/'\$/p" "$1" | sed "1s/^$2='//; \$s/'\$//"
}

_integrity_block() {
  sed -n '/^# >>> skill-integrity/,/^# <<< skill-integrity/p' "$1"
}

_pin_value() {
  local name="$1" file="$2"
  sed -n "s/^${name}=\"\\([^\"]*\\)\"\$/\\1/p" "$file" | head -n 1
}

_digest_for_tag() {
  local tag="$1" tmp digest
  tmp="$(mktemp -d)"
  if ! git archive --format=tar "$tag" skills/minara | tar -x -C "$tmp"; then
    rm -rf "$tmp"
    return 1
  fi
  digest="$(_skill_tree_digest "$tmp/skills/minara")" || { rm -rf "$tmp"; return 1; }
  rm -rf "$tmp"
  printf '%s\n' "$digest"
}

_tag_skill_version() {
  git show "$1:skills/minara/SKILL.md" | grep -m1 '^version:' \
    | sed 's/^version:[[:space:]]*["'"'"']\{0,1\}\([^"'"'"']*\)["'"'"']\{0,1\}/\1/'
}

_check() {
  local failed=0 reference_block version digest file expected

  reference_block="$(_integrity_block scripts/pin-skill-release.sh)"
  version="$(_pin_value MINARA_SKILL_VERSION "${SETUP_SCRIPTS[0]}")"
  digest="$(_pin_value MINARA_SKILL_SHA256 "${SETUP_SCRIPTS[0]}")"

  local managed_reference
  managed_reference="$(sed -n '/^# >>> managed-section/,/^# <<< managed-section/p' "${SETUP_SCRIPTS[0]}")"
  if [[ -z "$managed_reference" ]]; then
    echo "FAIL: ${SETUP_SCRIPTS[0]}: managed-section block not found" >&2
    failed=1
  fi
  for file in "${SETUP_SCRIPTS[@]}"; do
    if [[ "$(sed -n '/^# >>> managed-section/,/^# <<< managed-section/p' "$file")" != "$managed_reference" ]]; then
      echo "FAIL: $file: managed-section block differs from ${SETUP_SCRIPTS[0]}" >&2
      failed=1
    fi
    if [[ "$(_integrity_block "$file")" != "$reference_block" ]]; then
      echo "FAIL: $file: skill-integrity block differs from scripts/pin-skill-release.sh" >&2
      failed=1
    fi
    if [[ "$(_pin_value MINARA_SKILL_VERSION "$file")" != "$version" \
       || "$(_pin_value MINARA_SKILL_SHA256 "$file")" != "$digest" ]]; then
      echo "FAIL: $file: pin differs from ${SETUP_SCRIPTS[0]}" >&2
      failed=1
    fi
  done

  if [[ -z "$version" || -z "$digest" ]]; then
    echo "FAIL: MINARA_SKILL_VERSION / MINARA_SKILL_SHA256 not found in ${SETUP_SCRIPTS[0]}" >&2
    exit 1
  fi

  if ! git rev-parse -q --verify "refs/tags/v$version" >/dev/null; then
    echo "FAIL: tag v$version does not exist. Publish the release before pinning it." >&2
    exit 1
  fi

  if [[ "$(_tag_skill_version "v$version")" != "$version" ]]; then
    echo "FAIL: SKILL.md at tag v$version does not declare version $version" >&2
    failed=1
  fi

  expected="$(_digest_for_tag "v$version")"
  if [[ "$expected" != "$digest" ]]; then
    echo "FAIL: pinned digest $digest does not match tag v$version ($expected)" >&2
    failed=1
  fi

  # Skill docs must not show double-quoted free text for ask/research/chat
  if ! bash scripts/lint-skill-docs.sh; then
    failed=1
  fi

  # skills/minara/setup.md must offer the same sections the setup scripts write,
  # so a section added by the agent is recognised (and removable) by the scripts.
  local setup_got setup_want marker='<!-- minara:end -->'
  setup_got="$(awk '/^```$/ { inside = !inside; if (!inside) print "----"; next } inside { print }' skills/minara/setup.md)"
  setup_want="$(
    printf '%s\n%s\n----\n' "$(_script_block scripts/claudecode-minara-skill-setup.sh CLAUDE_MD_BLOCK)" "$marker"
    printf '%s\n%s\n----\n' "$(_script_block scripts/openclaw-minara-skill-setup.sh AGENTS_BLOCK)" "$marker"
    printf '%s\n%s\n----\n' "$(_script_block scripts/openclaw-minara-skill-setup.sh MEMORY_BLOCK)" "$marker"
    printf '%s\n%s\n----\n' "$(_script_block scripts/hermes-minara-skill-setup.sh MEMORY_MD_BLOCK)" "$marker"
  )"
  if [[ "$setup_got" != "$setup_want" ]]; then
    echo "FAIL: skills/minara/setup.md blocks differ from the setup scripts' blocks" >&2
    failed=1
  fi

  local cli published
  cli="$(_pin_value MINARA_CLI_VERSION "${SETUP_SCRIPTS[0]}")"
  for file in "${SETUP_SCRIPTS[@]}"; do
    if [[ "$(_pin_value MINARA_CLI_VERSION "$file")" != "$cli" ]]; then
      echo "FAIL: $file: MINARA_CLI_VERSION differs from ${SETUP_SCRIPTS[0]}" >&2
      failed=1
    fi
  done
  if [[ ! "$cli" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "FAIL: MINARA_CLI_VERSION '$cli' is not an exact version" >&2
    failed=1
  else
    published="$(npm view "minara@$cli" version 2>/dev/null || true)"
    if [[ "$published" != "$cli" ]]; then
      echo "FAIL: minara@$cli is not published on npm" >&2
      failed=1
    fi
  fi
  if grep -n 'minara@latest' "${SETUP_SCRIPTS[@]}" >&2; then
    echo "FAIL: unpinned minara@latest in a setup script (above)" >&2
    failed=1
  fi
  if ! grep -q '"package": "minara@[0-9][0-9.]*"' skills/minara/SKILL.md; then
    echo "FAIL: SKILL.md metadata must install an exact minara version, not @latest" >&2
    failed=1
  fi

  if [[ "$failed" -ne 0 ]]; then
    exit 1
  fi
  echo "OK: setup scripts pin skill v$version ($digest) and CLI $cli"
}

_pin_cli() {
  local version="$1" file
  if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "Error: '$version' is not a CLI version like 0.4.8." >&2
    exit 2
  fi
  if [[ "$(npm view "minara@$version" version 2>/dev/null || true)" != "$version" ]]; then
    echo "Error: minara@$version is not published on npm." >&2
    exit 1
  fi
  for file in "${SETUP_SCRIPTS[@]}"; do
    sed -i.bak -e "s/^MINARA_CLI_VERSION=\".*\"\$/MINARA_CLI_VERSION=\"$version\"/" "$file"
    rm -f "$file.bak"
  done
  echo "Pinned setup scripts to minara CLI $version"
}

_pin() {
  local tag="$1" version digest file
  version="${tag#v}"
  tag="v$version"

  if [[ ! "$version" =~ ^[0-9]+(\.[0-9]+){0,2}$ ]]; then
    echo "Error: '$1' is not a release tag like v3.0.5." >&2
    exit 2
  fi
  if ! git rev-parse -q --verify "refs/tags/$tag" >/dev/null; then
    echo "Error: tag $tag not found. Run 'git fetch --tags' or publish the release first." >&2
    exit 1
  fi
  if [[ "$(_tag_skill_version "$tag")" != "$version" ]]; then
    echo "Error: SKILL.md at $tag does not declare version $version." >&2
    exit 1
  fi

  digest="$(_digest_for_tag "$tag")"
  for file in "${SETUP_SCRIPTS[@]}"; do
    sed -i.bak \
      -e "s/^MINARA_SKILL_VERSION=\".*\"\$/MINARA_SKILL_VERSION=\"$version\"/" \
      -e "s/^MINARA_SKILL_SHA256=\".*\"\$/MINARA_SKILL_SHA256=\"$digest\"/" \
      "$file"
    rm -f "$file.bak"
  done
  echo "Pinned setup scripts to $tag ($digest)"
}

case "${1:-}" in
  --check) _check ;;
  --cli) _pin_cli "${2:-}" ;;
  v[0-9]* | [0-9]*) _pin "$1" ;;
  *)
    echo "Usage: $0 <release tag, e.g. v3.0.5> | --cli <version, e.g. 0.4.8> | --check" >&2
    exit 2
    ;;
esac
