#!/bin/bash
# PreToolUse guard: exit 2 blocks the tool call and shows stderr to Claude.
input=$(cat)
tool=$(jq -r '.tool_name' <<<"$input")

block() { echo "blocked by guard hook: $1" >&2; exit 2; }

if [ "$tool" = Bash ]; then
  # Check each command of a chain separately so `cd x && rm -rf y` is caught too.
  while IFS= read -r seg; do
    if grep -Eq '(^|[^[:alnum:]_.-])rm[[:space:]]' <<<"$seg" &&
      grep -Eq '[[:space:]](-[[:alpha:]]*[rR]|--recursive)' <<<"$seg" &&
      grep -Eq '[[:space:]](-[[:alpha:]]*f|--force)' <<<"$seg"; then
      block "rm -rf"
    fi
    if grep -Eq '(^|[^[:alnum:]_.-])git[[:space:]].*push' <<<"$seg" &&
      grep -Eq '[[:space:]](--force|-[[:alpha:]]*f[[:alpha:]]*([[:space:]]|$)|\+[^[:space:]])' <<<"$seg"; then
      block "force push"
    fi
    grep -Eq '(^|[^[:alnum:]_.-])git[[:space:]].*reset[[:space:]].*--hard' <<<"$seg" && block "git reset --hard"
    grep -Eq '(^|[^[:alnum:]_.-])git[[:space:]].*clean' <<<"$seg" && block "git clean"
    grep -Eq '(^|[^[:alnum:]_.-])sudo([[:space:]]|$)' <<<"$seg" && block "sudo"
  done < <(jq -r '.tool_input.command' <<<"$input" | tr ';&|' '\n\n\n')
  exit 0
fi

file=$(jq -r '.tool_input.file_path // .tool_input.notebook_path // empty' <<<"$input")
[ -n "$file" ] || exit 0
dir=$(dirname "$file")
while [ ! -d "$dir" ]; do dir=$(dirname "$dir"); done
case "$(git -C "$dir" branch --show-current 2>/dev/null)" in
  main | master) block "editing on the default branch; create a branch first (git checkout -b feature/<topic>)" ;;
esac
exit 0
