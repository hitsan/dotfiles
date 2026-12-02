#!/bin/bash
# PostToolUse: format edited .nix files. Exit 2 feeds nixfmt's parse error back to Claude.
file=$(jq -r '.tool_input.file_path // empty')
[[ $file == *.nix && -f $file ]] || exit 0
nixfmt "$file" || exit 2
