#!/bin/bash
# PreToolUse guard: exit 2 blocks the tool call and shows stderr to Claude.
block() { echo "blocked by guard hook: $1" >&2; exit 2; }
command -v jq >/dev/null || block "jq not found"

input=$(cat)
tool=$(jq -r '.tool_name' <<<"$input")

if [ "$tool" = Bash ]; then
  # Drop heredoc bodies and quoted text with spaces (commit messages etc.) so their words
  # aren't read as commands; single-token quotes like '+main' are unwrapped instead.
  read -r -d '' strip <<'JQ'
.tool_input.command
| gsub("<<-?\\s*[\"']?(?<d>\\w+)[\"']?[^\\n]*\\n(?:.|\\n)*?\\n\\s*\\k<d>(?=\\n|$)"; "")
| gsub("\"(?<q>(?:\\\\.|[^\"\\\\])*)\"|'(?<s>[^']*)'"; ((.q // .s) as $t | if ($t | test("\\s")) then "" else $t end))
JQ
  p='(^|[^[:alnum:]_.-])'
  args='([[:space:]]+[^[:space:]]+)*[[:space:]]+'
  # Check each command of a chain separately so `cd x && rm -rf y` is caught too.
  while IFS= read -r seg; do
    grep -Eq "${p}rm${args}(-[[:alpha:]]*[rR]|--recursive)" <<<"$seg" &&
      grep -Eq "${p}rm${args}(-[[:alpha:]]*f|--force)" <<<"$seg" && block "rm -rf"
    grep -Eq "${p}git${args}push${args}(--force|--mirror|-[[:alpha:]]*f[[:alpha:]]*([[:space:]]|$)|\+)" <<<"$seg" && block "force push"
    grep -Eq "${p}git${args}reset${args}--hard" <<<"$seg" && block "git reset --hard"
    grep -Eq "${p}git${args}clean([[:space:]]|$)" <<<"$seg" && block "git clean"
    grep -Eq "${p}sudo([[:space:]]|$)" <<<"$seg" && block "sudo"
  done < <(jq -r "$strip" <<<"$input" | tr ';&|' '\n\n\n')
  exit 0
fi

file=$(jq -r '.tool_input.file_path // .tool_input.notebook_path // empty' <<<"$input")
[ -n "$file" ] || exit 0
# Resolve symlinks: ~/.claude/settings.json points into the dotfiles repo.
file=$(realpath -m "$file")
dir=$(dirname "$file")
while [ ! -d "$dir" ]; do dir=$(dirname "$dir"); done
case "$(git -C "$dir" branch --show-current 2>/dev/null)" in
  main | master) block "editing on the default branch; create a branch first (git checkout -b feature/<topic>)" ;;
esac
exit 0
