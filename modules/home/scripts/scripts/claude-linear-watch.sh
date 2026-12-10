#!/usr/bin/env bash
# Listen to Hyprland window events. When Firefox shows a new Linear issue,
# select the Claude tab for that issue (claude-linear).

if ! command -v socat >/dev/null 2>&1; then
  echo "socat is required but not installed; aborting" >&2
  exit 1
fi

# Linear issue ID in the most recently focused Firefox window, or empty.
issue_in_firefox() {
  hyprctl clients -j | jq -r '
    [.[] | select(.class == "firefox")] | sort_by(.focusHistoryID) | .[0].title // empty
  ' | sed -nE 's/^([A-Z][A-Z0-9]*-[0-9]+) .*/\1/p'
}

last_issue=""

handle() {
  case "$1" in
    windowtitlev2*"— Mozilla Firefox" | activewindowv2*)
      local issue_id
      issue_id=$(issue_in_firefox)
      [ -n "$issue_id" ] && [ "$issue_id" != "$last_issue" ] || return
      last_issue="$issue_id"
      claude-linear --no-focus
      ;;
  esac
}

socat -U - "UNIX-CONNECT:$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock" |
  while read -r line; do
    handle "$line"
  done
