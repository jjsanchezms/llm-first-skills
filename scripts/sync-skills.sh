#!/usr/bin/env bash
# Sync LLM-first skills from this repo to local Claude Code and Copilot skill directories.
# Usage: bash scripts/sync-skills.sh

set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SKILLS_DIR="$REPO_DIR/skills"

CLAUDE_SKILLS="$HOME/.claude/skills"
COPILOT_SKILLS="$HOME/.copilot/skills"

SKILLS=(llm-first-audit llm-first-init llm-first-planner-sync llm-first-reporting llm-first-self-update llm-first-update llm-first-vibehub)

copied=0
for skill in "${SKILLS[@]}"; do
  src="$SKILLS_DIR/$skill/SKILL.md"
  if [[ ! -f "$src" ]]; then
    echo "SKIP  $skill — no SKILL.md in repo"
    continue
  fi

  # Claude Code
  if [[ -d "$CLAUDE_SKILLS/$skill" ]]; then
    cp "$src" "$CLAUDE_SKILLS/$skill/SKILL.md"
    echo "  -> $CLAUDE_SKILLS/$skill/SKILL.md"
    copied=$((copied + 1))
  fi

  # Copilot — top level
  if [[ -d "$COPILOT_SKILLS/$skill" ]]; then
    cp "$src" "$COPILOT_SKILLS/$skill/SKILL.md"
    echo "  -> $COPILOT_SKILLS/$skill/SKILL.md"
    copied=$((copied + 1))
  fi

  # Copilot — nested subdir (Copilot's convention)
  if [[ -d "$COPILOT_SKILLS/$skill/$skill" ]]; then
    cp "$src" "$COPILOT_SKILLS/$skill/$skill/SKILL.md"
    echo "  -> $COPILOT_SKILLS/$skill/$skill/SKILL.md"
    copied=$((copied + 1))
  fi

  echo "OK    $skill"
done

echo ""
echo "Done — $copied file(s) copied."
