#!/bin/bash
file_path=$(jq -r '.tool_input.file_path // empty')
case "$file_path" in
  */CLAUDE.md|*/SKILL.md|*/agents/*.md|*/commands/*.md|*/.claude/rules/*.md)
    jq -n '{hookSpecificOutput: {hookEventName: "PreToolUse", additionalContext: "You are editing a Claude instruction file. Load the writing-claude-instructions skill if you have not in this session. To change a line, try deleting words first."}}'
    ;;
esac
