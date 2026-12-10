#!/usr/bin/env bash
# Open or select the Claude session for the Linear issue shown in Firefox.
# Every issue gets one tab in a dedicated kitty window (class claude-linear).
# The session ID is derived from the issue ID, so the same issue always
# resumes the same conversation.
#
# Usage: claude-linear [--no-focus]
#   --no-focus  select the tab but do not raise the kitty window
#               (used by claude-linear-watch)

WORK_DIR="$HOME/Work/aino-stack"
KITTY_CLASS="claude-linear"
MAX_TABS=5

focus=1
[ "$1" = "--no-focus" ] && focus=0

# Title of the most recently focused Firefox window, e.g.
# "ENG-3003 Chat turn shows as dead — Mozilla Firefox"
title=$(hyprctl clients -j | jq -r '
  [.[] | select(.class == "firefox")] | sort_by(.focusHistoryID) | .[0].title // empty
')
title="${title% — Mozilla Firefox}"

# Linear issue pages are titled "<ID> <issue title>".
if [[ ! "$title" =~ ^([A-Z][A-Z0-9]*-[0-9]+)\ (.+)$ ]]; then
  [ "$focus" = 1 ] && notify-send "claude-linear" "No Linear issue open in Firefox"
  exit 1
fi
issue_id="${BASH_REMATCH[1]}"
session_id=$(uuidgen --sha1 --namespace @url --name "linear:$issue_id")

# Start the dedicated kitty window if it does not exist yet.
kitty_pid=$(hyprctl clients -j | jq -r --arg class "$KITTY_CLASS" '
  [.[] | select(.class == $class)] | .[0].pid // empty
')
if [ -z "$kitty_pid" ]; then
  kitty --class "$KITTY_CLASS" --directory "$WORK_DIR" >/dev/null 2>&1 &
  kitty_pid=$!
  new_kitty=1
  disown
fi

socket="/tmp/kitty-${kitty_pid}"
for _ in $(seq 50); do
  [ -S "$socket" ] && break
  sleep 0.1
done

kc() { kitty @ --to "unix:$socket" "$@"; }

# A new kitty window starts with a shell tab. Remember it, so it can be
# closed once the issue tab is open.
shell_tab_id=""
if [ "$new_kitty" = 1 ]; then
  shell_tab_id=$(kc ls | jq -r '.[0].tabs[0].id')
fi

# 1-based index of the tab that holds this issue, empty if there is none.
tab_index=$(kc ls | jq -r --arg id "$issue_id" '
  .[0].tabs | to_entries[]
  | select(any(.value.windows[]; .user_vars.linear_issue == $id))
  | .key + 1
' | head -1)

if [ -z "$tab_index" ]; then
  # Claude stores sessions per project directory, with "/" and "." as "-".
  session_file="$HOME/.claude/projects/${WORK_DIR//[\/.]/-}/${session_id}.jsonl"
  if [ -f "$session_file" ]; then
    cmd=(claude --resume "$session_id" -n "$title")
  else
    cmd=(claude --session-id "$session_id" -n "$title")
  fi
  kc launch --type=tab --cwd "$WORK_DIR" --tab-title "$issue_id" \
    --var "linear_issue=$issue_id" "${cmd[@]}" >/dev/null
  [ -n "$shell_tab_id" ] && kc close-tab --match "id:$shell_tab_id"
elif [ "$focus" = 0 ]; then
  # goto_tab switches the tab without asking Hyprland to focus kitty.
  kc action --match "var:linear_issue=$issue_id" goto_tab "$tab_index"
fi

# Keep at most MAX_TABS issue tabs. Close the least recently used idle
# sessions first. Their conversations stay on disk and resume next time.
mapfile -t old_tabs < <(kc ls | jq -r --arg id "$issue_id" '
  .[0] as $os_window
  | [ $os_window.tabs[]
      | select(.windows[0].user_vars.linear_issue as $issue
               | $issue != null and $issue != $id)
      | .id as $tab_id
      | { id, pid: .windows[0].pid,
          rank: (($os_window.active_tab_history | index($tab_id)) // -1) } ]
  | sort_by(.rank) | .[] | "\(.id) \(.pid)"
')
extra=$(( ${#old_tabs[@]} + 1 - MAX_TABS ))
for entry in "${old_tabs[@]}"; do
  [ "$extra" -gt 0 ] || break
  read -r tab_id claude_pid <<<"$entry"
  status=$(jq -r '.status' "$HOME/.claude/sessions/${claude_pid}.json" 2>/dev/null)
  [ "$status" = "idle" ] || continue
  kc close-tab --match "id:$tab_id"
  extra=$((extra - 1))
done

if [ "$focus" = 1 ]; then
  kc focus-window --match "var:linear_issue=$issue_id"
fi
