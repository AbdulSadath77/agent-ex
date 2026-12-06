#!/usr/bin/env bash
# Install the agents in this repo as Agent Skills, plus Kiro custom agents.
#
# Usage:
#   ./install.sh                     install every agent for your user (all projects)
#   ./install.sh --project DIR       install into one project folder instead
#   ./install.sh --field NAME        install only one field, e.g. business-analysis
#   ./install.sh --uninstall         remove what this script installed (same flags apply)
#   ./install.sh --list              list the agents in this repo
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
marker="https://github.com/AbdulSadath77/agent-ex"
base="$HOME"
field="*"
mode="install"

while [ $# -gt 0 ]; do
  case "$1" in
    --project) base="$(cd "${2:?--project needs a folder}" && pwd)"; shift 2 ;;
    --field) field="${2:?--field needs a name}"; shift 2 ;;
    --uninstall) mode="uninstall"; shift ;;
    --list) mode="list"; shift ;;
    -h|--help) sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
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
  "tools": ["read", "write", "shell", "web", "@mcp"],
  "includeMcpJson": true,
  "welcomeMessage": "Say \"start the case study\" to begin, or \"continue\" to pick up where you left off."
}
JSON
}

seen=" "
for skill in "${skills[@]}"; do
  src="$(dirname "$skill")"
  name="$(basename "$src")"
  fld="$(basename "$(dirname "$src")")"
  case "$seen" in *" $name "*) echo "Duplicate agent name: $name. Agent names must be unique across fields." >&2; exit 1 ;; esac
  seen="$seen$name "
  agent_file="$base/.kiro/agents/$name.json"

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
      if [ ! -e "$agent_file" ] || ours "$agent_file" "file://../skills/$name/SKILL.md"; then
        mkdir -p "$base/.kiro/agents"
        kiro_agent "$name" "$(sed -n 's/^description: //p' "$skill" | head -1)" > "$agent_file"
      else
        echo "  skip .kiro/agents/$name.json: a different agent with this name is already there" >&2
      fi
      echo "Installed $fld/$name" ;;

    uninstall)
      for d in "${skill_dirs[@]}"; do
        target="$base/$d/$name"
        if ours "$target/SKILL.md" "$marker"; then rm -rf "$target"; fi
      done
      if ours "$agent_file" "file://../skills/$name/SKILL.md"; then rm -f "$agent_file"; fi
      echo "Removed $fld/$name" ;;
  esac
done

if [ "$mode" != "list" ]; then
  echo "Done. Target: $base"
fi
