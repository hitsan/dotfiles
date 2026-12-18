#!/usr/bin/env bash
# Usage: zellij-tab-status [icon | -]
# The tab-name API this module offers to other tools (e.g. the Claude Code zellij
# plugin). Names the caller's zellij tab after the icon each pane registered plus
# the first registrant's project ($PWD):
#   <icon>  register this pane's icon, then redraw
#   -       remove this pane's entry, then redraw
#   (none)  redraw only; the shell prompt calls this so a neighbouring shell
#           doesn't wipe another pane's icon
# The caller's pane and tab come from the inherited ZELLIJ_SESSION_NAME and
# ZELLIJ_PANE_ID, resolved on every call; outside zellij it does nothing. Panes
# share one state file per tab, so the write is locked.
[ -n "${ZELLIJ_SESSION_NAME:-}" ] && [ -n "${ZELLIJ_PANE_ID:-}" ] || exit 0
icon="${1:-}"
z() { zellij -s "$ZELLIJ_SESSION_NAME" action "$@" 2>/dev/null; }

dirname=$(basename "$PWD")
# Shortened only beside icons; a tab with no icon keeps the whole name.
project="$dirname"
[ ${#project} -gt 12 ] && project="${project:0:6}..."

panes=$(z list-panes -t -j | jq -c '[.[] | select(.is_plugin == false)]') || exit 0
tab=$(jq -r --arg p "$ZELLIJ_PANE_ID" '.[] | select((.id | tostring) == $p) | .tab_id' <<< "$panes")
[ -n "$tab" ] || exit 0

dir="${ZELLIJ_TAB_STATUS_DIR:-/tmp/zellij-tab-status}"
mkdir -p "$dir"
state="$dir/$ZELLIJ_SESSION_NAME-tab-$tab.json"
[ -f "$state" ] || echo '{}' > "$state"

(
  flock -x 200
  jq --argjson alive "$(jq '[.[].id | tostring]' <<< "$panes")" --arg p "$ZELLIJ_PANE_ID" \
    --arg icon "$icon" --arg project "$project" '
      with_entries(select(.key as $k | $alive | index($k)))
      | if $icon == "" then . elif $icon == "-" then del(.[$p]) else .[$p] = {icon: $icon, project: $project} end
    ' "$state" > "$state.tmp" && mv "$state.tmp" "$state"
  name=$(jq -r --arg dirname "$dirname" '
    to_entries | sort_by(.key | tonumber)
    | if length == 0 then $dirname else "\(map(.value.icon) | join("|")) \(.[0].value.project)" end
  ' "$state")
  z rename-tab -t "$tab" "$name"
) 200> "$state.lock"
