#!/usr/bin/env bash
# Check every agent in this repo, then test install.sh in temporary folders.
# Run it before you commit a new or changed agent: ./check.sh
# The companion skill test needs internet. Without it, that test is skipped.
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

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# 2. install.sh installs every agent, keeps other people's skills, and uninstalls cleanly.
first="$(basename "$(dirname "${skills[0]}")")"
mkdir -p "$tmp/.claude/skills/$first"
echo "someone else's skill" > "$tmp/.claude/skills/$first/SKILL.md"

out="$("$repo/install.sh" --project "$tmp" --no-companions 2>&1)" || err "install.sh failed: ${out##*$'\n'}"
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
  sub="$tmp/.claude/agents/$name.md"
  if grep -q '^  subagent: "no"' "$skill"; then
    [ ! -e "$sub" ] || err "install: $name says subagent \"no\" but got a Claude Code subagent"
  else
    grep -qx "  - $name" "$sub" 2> /dev/null || err "install: $sub is missing or does not preload the $name skill"
  fi
done
grep -qx "someone else's skill" "$tmp/.claude/skills/$first/SKILL.md" || err "install overwrote a skill it did not install"

"$repo/install.sh" --project "$tmp" --no-companions --uninstall > /dev/null 2>&1 || err "install.sh --uninstall failed"
grep -qx "someone else's skill" "$tmp/.claude/skills/$first/SKILL.md" || err "uninstall removed a skill it did not install"
rm -rf "$tmp/.claude/skills/$first"
left="$(find "$tmp" -type f | head -1)"
[ -z "$left" ] || err "uninstall left files behind, e.g. ${left#"$tmp"/}"

# 3. Companion skills: installed with a valid header and license, existing skills kept, clean uninstall.
mkdir -p "$tmp/.kiro/skills/raci-matrix"
echo "someone else's skill" > "$tmp/.kiro/skills/raci-matrix/SKILL.md"
out="$("$repo/install.sh" --project "$tmp" --companions-only 2>&1)" || err "install.sh --companions-only failed: ${out##*$'\n'}"
case "$out" in
  *"skip companion skills"*) echo "SKIP companion test: ${out##*skip companion skills: }" ;;
  *)
    n=0
    for f in "$tmp"/.agents/skills/*/SKILL.md "$tmp"/.claude/skills/*/SKILL.md "$tmp"/.kiro/skills/*/SKILL.md; do
      [ "$f" = "$tmp/.kiro/skills/raci-matrix/SKILL.md" ] && continue
      n=$((n + 1))
      folder="$(basename "$(dirname "$f")")"
      [ "$(sed -n 2p "$f")" = "name: $folder" ] || err "companion: $f has no valid name line"
      line="$(sed -n 3p "$f")"
      case "$line" in 'description: "'?*'"') ;; *) err "companion: $f has no valid description line" ;; esac
      [ ${#line} -le 1040 ] || err "companion: $f description is longer than 1024 characters"
      [ -f "$(dirname "$f")/LICENSE.txt" ] || err "companion: $(dirname "$f") has no LICENSE.txt"
    done
    [ "$n" -gt 0 ] || err "companion: no skills were installed"
    grep -qx "someone else's skill" "$tmp/.kiro/skills/raci-matrix/SKILL.md" || err "companion install overwrote a skill it did not install"
    "$repo/install.sh" --project "$tmp" --companions-only --uninstall > /dev/null 2>&1 || err "companion uninstall failed"
    grep -qx "someone else's skill" "$tmp/.kiro/skills/raci-matrix/SKILL.md" || err "companion uninstall removed a skill it did not install"
    rm -rf "$tmp/.kiro/skills/raci-matrix"
    left="$(find "$tmp" -type f | head -1)"
    [ -z "$left" ] || err "companion uninstall left files behind, e.g. ${left#"$tmp"/}"
    echo "Companion test: $n skill folders checked." ;;
esac

if [ $fail -eq 0 ]; then
  echo "All checks passed (${#skills[@]} agents)."
else
  exit 1
fi
