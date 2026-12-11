#!/usr/bin/env bash
# Set how the face opens, from the bar menu.
#
# The settings live in config.json like every other face parameter, so the bar does not
# touch the file: it posts to the bridge, which clamps the value, saves it, and reconciles
# the login autostart entry in the same step. One code path, whether the change comes from
# the panel or from the menu.
set -u
PORT="${HERMES_FACE_PORT:-9120}"
PORT="${HERMES_FACE_PORT_OVERRIDE:-$PORT}"
URL="http://127.0.0.1:${PORT}/params"
CONFIG="${HERMES_FACE_HOME:-$HOME/.local/share/hermes-face}/config.json"

say() { printf '%s\n' "$*"; }

post() {
  curl -sf -m 5 -X POST -H 'Content-Type: application/json' -d "$1" "$URL" >/dev/null 2>&1
}

current_mode() { jq -r '.params.launchMode // 0' "$CONFIG" 2>/dev/null || echo 0; }
current_login() { jq -r '.params.launchAtStartup // 0' "$CONFIG" 2>/dev/null || echo 0; }

# A window mode that only applies at the next login is a setting nobody can see working.
# If a face window is open, close it and open it again in the new mode. Hyprland is told to
# re-read its window rules first, because those rules used to force fullscreen and would
# keep doing so until reloaded.
reopen_face() {
  local profile="${XDG_DATA_HOME:-$HOME/.local/share}/hermes-face-kiosk"
  command -v hyprctl >/dev/null 2>&1 && hyprctl reload >/dev/null 2>&1
  if pgrep -f -- "--user-data-dir=$profile" >/dev/null 2>&1; then
    pkill -f -- "--user-data-dir=$profile" >/dev/null 2>&1
    for _ in $(seq 1 25); do
      pgrep -f -- "--user-data-dir=$profile" >/dev/null 2>&1 || break
      sleep 0.2
    done
    sleep 0.4
    setsid "$HOME/.local/bin/hermes-face-kiosk" >/dev/null 2>&1 &
    say "Reopened the face in the new mode."
  fi
}

case "${1:-status}" in
  fullscreen)
    post '{"launchMode":0}' && { say "The face opens fullscreen."; reopen_face; } || say "Could not reach the face bridge."
    ;;
  windowed)
    post '{"launchMode":1}' && { say "The face opens in a window."; reopen_face; } || say "Could not reach the face bridge."
    ;;
  login-on)
    post '{"launchAtStartup":1}' && say "The face will open at startup." || say "Could not reach the face bridge."
    ;;
  login-off)
    post '{"launchAtStartup":0}' && say "The face will not open at startup." || say "Could not reach the face bridge."
    ;;
  toggle-login)
    if [ "$(current_login)" = "1" ]; then
      post '{"launchAtStartup":0}' && say "The face will not open at startup." || say "Could not reach the face bridge."
    else
      post '{"launchAtStartup":1}' && say "The face will open at startup." || say "Could not reach the face bridge."
    fi
    ;;
  status)
    if [ "$(current_mode)" = "1" ]; then say "open: windowed"; else say "open: fullscreen"; fi
    if [ "$(current_login)" = "1" ]; then say "open at startup: yes"; else say "open at startup: no"; fi
    ;;
  *)
    echo "usage: face-launch.sh fullscreen|windowed|login-on|login-off|toggle-login|status" >&2
    exit 2
    ;;
esac
