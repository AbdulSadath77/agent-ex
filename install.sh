#!/usr/bin/env bash
# Install the agents in this repo as Agent Skills, Kiro custom agents and Claude Code subagents.
# Also installs the companion skill pack the agents use, if it is not there yet.
#
# Usage:
#   ./install.sh                     install every agent for your user (all projects)
#   ./install.sh --project DIR       install into one project folder instead
#   ./install.sh --field NAME        install only one field, e.g. business-analysis
#   ./install.sh --no-companions     skip the companion skill pack
#   ./install.sh --companions-only   install only the companion skill pack
#   ./install.sh --uninstall         remove what this script installed (same flags apply)
#   ./install.sh --list              list the agents in this repo
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
marker="https://github.com/AbdulSadath77/agent-ex"
base="$HOME"
field="*"
mode="install"
agents=1
companions=1

# Companion skill pack, pinned to one reviewed commit. To update it: review the new
# commit, change the SHA here, and run ./check.sh.
companion_repo="45ck/business-analysis-skills"
companion_sha="4eedd98f84c7546d56ea6aab077e3846767e758a"
companion_field="business-analysis" # the field whose agents use this pack

while [ $# -gt 0 ]; do
  case "$1" in
    --project) base="$(cd "${2:?--project needs a folder}" && pwd)"; shift 2 ;;
    --field) field="${2:?--field needs a name}"; shift 2 ;;
    --no-companions) companions=0; shift ;;
    --companions-only) agents=0; shift ;;
    --uninstall) mode="uninstall"; shift ;;
    --list) mode="list"; shift ;;
    -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $1 (see --help)" >&2; exit 1 ;;
  esac
done

if [ "$field" != "*" ] && ! [[ "$field" =~ ^[a-z0-9-]+$ ]]; then
  echo "Field names use only a-z, 0-9 and hyphens: $field" >&2; exit 1
fi

shopt -s nullglob
skills=("$repo"/agents/$field/*/SKILL.md)
if [ ${#skills[@]} -eq 0 ]; then
  echo "No agents found for field: $field" >&2; exit 1
fi

# Skill folders read by the main tools:
#   .agents/skills  Codex, Cursor, Gemini CLI, OpenCode and other Agent Skills tools
#   .claude/skills  Claude Code
#   .kiro/skills    Kiro
skill_dirs=(.agents/skills .claude/skills .kiro/skills)

# A file is ours if it came from this repo. Never overwrite or remove anything else.
ours() { grep -qsF "$2" "$1"; }

kiro_agent() { # name, description -> Kiro agent that uses the installed skill as its prompt
  local desc="${2//\\/\\\\}"; desc="${desc//\"/\\\"}"
  cat <<JSON
{
  "name": "$1",
  "description": "$desc",
  "prompt": "file://../skills/$1/SKILL.md",
  "tools": ["read", "write", "shell", "web", "subagent", "@mcp"],
  "includeMcpJson": true,
  "welcomeMessage": "Tell me what you want to do, or say \"continue\" to pick up where you left off."
}
JSON
}

claude_agent() { # name, description -> Claude Code subagent that preloads the installed skill
  cat <<MD
---
name: $1
description: $2
skills:
  - $1
---
You are the $1 agent. Your full instructions are in the preloaded $1 skill.
You run as a subagent, so follow the skill's "subagent mode" section and end with its report.

<!-- Installed by $marker -->
MD
}

# The companion pack ships no Agent Skills header (or a non-standard one). Write a standard
# header: name = folder, description = "Purpose" line + "Use when" bullets. Keep the old header.
companion_skill() { # source SKILL.md, name
  awk -v name="$2" -v src="https://github.com/$companion_repo" -v by="$marker" '
    NR == 1 && $0 == "---" { inhead = 1; next }
    inhead && $0 == "---" { inhead = 0; next }
    inhead { meta[++m] = $0; next }
    { body[++n] = $0 }
    END {
      for (i = 1; i <= n; i++) {
        if (body[i] ~ /^## /) { sec = body[i]; continue }
        if (sec == "## Purpose" && purpose == "" && body[i] != "") purpose = body[i]
        if ((sec == "## Use when" || sec == "## Trigger this skill when") && body[i] ~ /^- /) {
          w = substr(body[i], 3); sub(/\.$/, "", w); when = when (when == "" ? "" : "; ") w
        }
      }
      d = purpose (when == "" ? "" : " Use when: " when ".")
      gsub(/\\/, "", d); gsub(/"/, "\047", d)
      if (length(d) > 1000) d = substr(d, 1, 997) "..."
      print "---"
      print "name: " name
      print "description: \"" d "\""
      print "license: MIT (see LICENSE.txt)"
      print "metadata:"
      print "  source: " src
      print "  installed-by: " by
      print "---"
      if (m) { print "<!-- Original header from the source pack:"; for (i = 1; i <= m; i++) print meta[i]; print "-->" }
      for (i = 1; i <= n; i++) print body[i]
    }' "$1"
}

install_companions() {
  if ! command -v curl > /dev/null || ! command -v tar > /dev/null; then
    echo "  skip companion skills: curl and tar are needed to download them" >&2; return 0
  fi
  local tmp src name d target added=0 kept=0
  tmp="$(mktemp -d)"
  if ! curl -fsSL "https://codeload.github.com/$companion_repo/tar.gz/$companion_sha" | tar -xz -C "$tmp" --strip-components=1; then
    echo "  skip companion skills: download failed" >&2; rm -rf "$tmp"; return 0
  fi
  for src in "$tmp"/.agents/skills/*/SKILL.md; do
    name="$(basename "$(dirname "$src")")"
    [[ "$name" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] || continue
    for d in "${skill_dirs[@]}"; do
      target="$base/$d/$name"
      if [ -e "$target" ] && ! ours "$target/SKILL.md" "installed-by: $marker"; then
        kept=$((kept + 1)); continue
      fi
      mkdir -p "$target"
      companion_skill "$src" "$name" > "$target/SKILL.md"
      cp "$tmp/LICENSE" "$target/LICENSE.txt"
      added=$((added + 1))
    done
  done
  rm -rf "$tmp"
  echo "Companion skills from $companion_repo: $added installed or updated, $kept kept (a skill with that name was already there)"
}

uninstall_companions() {
  local d f n=0
  for d in "${skill_dirs[@]}"; do
    for f in "$base/$d"/*/SKILL.md; do
      if ours "$f" "installed-by: $marker"; then rm -rf "$(dirname "$f")"; n=$((n + 1)); fi
    done
  done
  echo "Removed $n companion skill folders"
}

if [ "$agents" = 1 ]; then
  seen=" "
  for skill in "${skills[@]}"; do
    src="$(dirname "$skill")"
    name="$(basename "$src")"
    fld="$(basename "$(dirname "$src")")"
    case "$seen" in *" $name "*) echo "Duplicate agent name: $name. Agent names must be unique across fields." >&2; exit 1 ;; esac
    seen="$seen$name "
    kiro_file="$base/.kiro/agents/$name.json"
    claude_file="$base/.claude/agents/$name.md"
    desc="$(sed -n 's/^description: //p' "$skill" | head -1)"

    case "$mode" in
      list)
        echo "$fld/$name" ;;

      install)
        for d in "${skill_dirs[@]}"; do
          target="$base/$d/$name"
          if [ -e "$target" ] && ! ours "$target/SKILL.md" "$marker"; then
            echo "  skip $d/$name: a different skill with this name is already there" >&2; continue
          fi
          mkdir -p "$base/$d"
          rm -rf "$target"
          cp -R "$src" "$target"
        done
        if [ ! -e "$kiro_file" ] || ours "$kiro_file" "file://../skills/$name/SKILL.md"; then
          mkdir -p "$base/.kiro/agents"
          kiro_agent "$name" "$desc" > "$kiro_file"
        else
          echo "  skip .kiro/agents/$name.json: a different agent with this name is already there" >&2
        fi
        # Coordinators start subagents themselves. Claude Code subagents cannot, so they stay skills only.
        if ! grep -q '^  subagent: "no"' "$skill"; then
          if [ ! -e "$claude_file" ] || ours "$claude_file" "$marker"; then
            mkdir -p "$base/.claude/agents"
            claude_agent "$name" "$desc" > "$claude_file"
          else
            echo "  skip .claude/agents/$name.md: a different subagent with this name is already there" >&2
          fi
        fi
        echo "Installed $fld/$name" ;;

      uninstall)
        for d in "${skill_dirs[@]}"; do
          if ours "$base/$d/$name/SKILL.md" "$marker"; then rm -rf "$base/$d/$name"; fi
        done
        if ours "$kiro_file" "file://../skills/$name/SKILL.md"; then rm -f "$kiro_file"; fi
        if ours "$claude_file" "$marker"; then rm -f "$claude_file"; fi
        echo "Removed $fld/$name" ;;
    esac
  done
fi

if [ "$companions" = 1 ] && { [ "$field" = "*" ] || [ "$field" = "$companion_field" ]; }; then
  case "$mode" in
    list) echo "companion pack: $companion_repo at ${companion_sha:0:7} (used by $companion_field)" ;;
    install) install_companions ;;
    uninstall) uninstall_companions ;;
  esac
fi

if [ "$mode" != "list" ]; then
  echo "Done. Target: $base"
fi
