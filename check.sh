#!/usr/bin/env bash
# Check every agent in this repo, then test install.sh in a temporary folder.
# Run it before you commit a new or changed agent: ./check.sh
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
marker="source: https://github.com/AbdulSadath77/agent-ex"
fail=0
err() { echo "FAIL: $*" >&2; fail=1; }

skills=("$repo"/agents/*/*/SKILL.md)
[ -f "${skills[0]}" ] || { echo "FAIL: no agents/<field>/<agent>/SKILL.md found" >&2; exit 1; }

# 1. Every SKILL.md follows the Agent Skills rules and has the install marker.
for skill in "${skills[@]}"; do
  rel="${skill#"$repo"/}"
  folder="$(basename "$(dirname "$skill")")"
  [ "$(head -1 "$skill")" = "---" ] || err "$rel: must start with a --- header"
  header="$(awk 'NR == 1 { next } /^---$/ { exit } { print }' "$skill")"
  name="$(sed -n 's/^name: //p' <<<"$header")"
  desc="$(sed -n 's/^description: //p' <<<"$header")"
  [ "$name" = "$folder" ] || err "$rel: name '$name' must match the folder name '$folder'"
  { [[ "$name" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] && [ ${#name} -le 64 ]; } ||
    err "$rel: name must use lowercase letters, digits and single hyphens, max 64 characters"
  { [ -n "$desc" ] && [ ${#desc} -le 1024 ]; } || err "$rel: description must be one line of 1-1024 characters"
  case "$desc" in *": "* | \"* | \'*) err "$rel: description must not contain ': ' or start with a quote (it breaks YAML)" ;; esac
  grep -qF "$marker" <<<"$header" || err "$rel: header needs '  $marker' under metadata (install.sh uses it)"
done

# 2. install.sh installs every agent, keeps other people's skills, and uninstalls cleanly.
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
first="$(basename "$(dirname "${skills[0]}")")"
mkdir -p "$tmp/.claude/skills/$first"
echo "someone else's skill" > "$tmp/.claude/skills/$first/SKILL.md"

out="$("$repo/install.sh" --project "$tmp" 2>&1)" || err "install.sh failed: ${out##*$'\n'}"
for skill in "${skills[@]}"; do
  name="$(basename "$(dirname "$skill")")"
  for d in .agents/skills .claude/skills .kiro/skills; do
    [ "$d/$name" = ".claude/skills/$first" ] && continue
    cmp -s "$skill" "$tmp/$d/$name/SKILL.md" || err "install: $d/$name/SKILL.md is missing or different"
  done
  json="$tmp/.kiro/agents/$name.json"
  grep -qF "\"prompt\": \"file://../skills/$name/SKILL.md\"" "$json" 2> /dev/null || err "install: $json is missing or has the wrong prompt"
  if command -v python3 > /dev/null; then
    python3 -m json.tool "$json" > /dev/null 2>&1 || err "install: $name.json is not valid JSON"
  fi
done
grep -qx "someone else's skill" "$tmp/.claude/skills/$first/SKILL.md" || err "install overwrote a skill it did not install"

"$repo/install.sh" --project "$tmp" --uninstall > /dev/null 2>&1 || err "install.sh --uninstall failed"
grep -qx "someone else's skill" "$tmp/.claude/skills/$first/SKILL.md" || err "uninstall removed a skill it did not install"
rm -rf "$tmp/.claude/skills/$first"
left="$(find "$tmp" -type f | head -1)"
[ -z "$left" ] || err "uninstall left files behind, e.g. ${left#"$tmp"/}"

if [ $fail -eq 0 ]; then
  echo "All checks passed (${#skills[@]} agents)."
else
  exit 1
fi
