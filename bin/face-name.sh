#!/usr/bin/env bash
# Name this face. The name is what other faces see in their peer list and what they
# address when they talk to it.
#
# peering.json is the store; the peer bridge reads it at start, so a rename reloads the
# bridge rather than pretending a running process has changed its mind.
set -u
PREFIX="${HERMES_FACE_HOME:-$HOME/.local/share/hermes-face}"
FILE="$PREFIX/peering.json"
UNIT="${HERMES_FACE_PEER_UNIT:-face-peer.service}"

if ! command -v jq >/dev/null 2>&1; then
  echo "jq is needed to change the name." >&2
  exit 1
fi

if [ ! -f "$FILE" ]; then
  echo "No peering file at $FILE — enable face-to-face first (bin/face-peer-enable.sh)."
  exit 1
fi

current=$(jq -r '.name // "unnamed"' "$FILE" 2>/dev/null)
echo "This face is currently called: $current"
printf 'New name (blank keeps it): '
read -r new_name
[ -z "${new_name:-}" ] && { echo "Unchanged."; exit 0; }

# Keep the name short: it is spoken aloud and shown in another face's menu row.
new_name=$(printf '%s' "$new_name" | tr -d '\n\r' | cut -c1-40)
tmp="$FILE.tmp"
jq --arg n "$new_name" '.name = $n' "$FILE" >"$tmp" 2>/dev/null && mv "$tmp" "$FILE" || {
  echo "Could not write $FILE" >&2
  rm -f "$tmp"
  exit 1
}
echo "Renamed to: $new_name"

if command -v systemctl >/dev/null 2>&1; then
  if systemctl --user restart "$UNIT" >/dev/null 2>&1; then
    echo "The peer bridge restarted with the new name."
  else
    echo "Saved, but the bridge did not restart — restart $UNIT to put the name live."
  fi
fi
