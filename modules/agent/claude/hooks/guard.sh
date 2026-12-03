#!/bin/bash
# PreToolUse guard: exit 2 blocks the tool call and shows stderr to Claude.
block() { echo "blocked by guard hook: $1" >&2; exit 2; }
command -v jq >/dev/null || block "jq not found"

on_default_branch() {
  # A repo with no commits yet has nowhere else to branch from.
  git -C "$1" rev-parse -q --verify HEAD >/dev/null || return 0
  case "$(git -C "$1" branch --show-current 2>/dev/null)" in
    main | master) block "$2 on the default branch; create a branch first (git checkout -b feature/<topic>)" ;;
  esac
}
# Resolve $2 against $1 the way `cd` / `git -C` would.
resolve() { local t=${2/#\~/$HOME}; case $t in /*) echo "$t" ;; *) echo "$1/$t" ;; esac; }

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
  dir=$(jq -r '.cwd // empty' <<<"$input")
  dir=${dir:-$PWD}
  # Check each command of a chain separately so `cd x && rm -rf y` is caught too.
  while IFS= read -r seg; do
    grep -Eq "${p}rm${args}(-[[:alpha:]]*[rR]|--recursive)" <<<"$seg" &&
      grep -Eq "${p}rm${args}(-[[:alpha:]]*f|--force)" <<<"$seg" && block "rm -rf"
    grep -Eq "${p}git${args}push${args}(--force|--mirror|-[[:alpha:]]*f[[:alpha:]]*([[:space:]]|$)|\+)" <<<"$seg" && block "force push"
    grep -Eq "${p}git${args}reset${args}--hard" <<<"$seg" && block "git reset --hard"
    grep -Eq "${p}git${args}clean([[:space:]]|$)" <<<"$seg" && block "git clean"
    grep -Eq "${p}sudo([[:space:]]|$)" <<<"$seg" && block "sudo"
    # Track `cd` within the chain so `cd repo && git commit` checks the right repo.
    [[ $seg =~ ^[[:space:]]*cd[[:space:]]+([^[:space:]]+) ]] && dir=$(resolve "$dir" "${BASH_REMATCH[1]}")
    if grep -Eq "${p}git${args}commit([[:space:]]|$)" <<<"$seg"; then
      target=$dir
      [[ $seg =~ git[[:space:]]+-C[[:space:]]+([^[:space:]]+) ]] && target=$(resolve "$dir" "${BASH_REMATCH[1]}")
      on_default_branch "$target" "git commit"
    fi
  done < <(jq -r "$strip" <<<"$input" | tr ';&|' '\n\n\n')
  exit 0
fi

file=$(jq -r '.tool_input.file_path // .tool_input.notebook_path // empty' <<<"$input")
[ -n "$file" ] || exit 0
# Resolve symlinks: ~/.claude/settings.json points into the dotfiles repo.
file=$(realpath -m "$file")
dir=$(dirname "$file")
while [ ! -d "$dir" ]; do dir=$(dirname "$dir"); done
on_default_branch "$dir" "editing"
exit 0
