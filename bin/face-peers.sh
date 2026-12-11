#!/usr/bin/env bash
# Who this face is, and which faces it can see on the LAN.
#
# Reads the peer bridge rather than peering.json: the bridge holds the live view (who is
# present, when each was last heard) and its own name, so the answer matches what the
# face itself believes instead of what the file said at boot.
set -u
PORT="${HERMES_FACE_PEER_PORT:-9910}"
URL="http://127.0.0.1:${PORT}/peers"

if ! command -v jq >/dev/null 2>&1; then
  echo "jq is needed to read the peer list." >&2
  exit 1
fi

data=$(curl -sf -m 5 "$URL" 2>/dev/null) || {
  echo "The face-to-face bridge is not answering on port $PORT."
  echo "Enable it with: hermes-face-peer-enable  (or the plugin's bin/face-peer-enable.sh)"
  exit 1
}

name=$(printf '%s' "$data" | jq -r '.me.name // "?"')
id=$(printf '%s' "$data" | jq -r '.me.id // "?"')
mode=$(printf '%s' "$data" | jq -r '.mode // "?"')
echo "I am ${name} (${id}), mode: ${mode}"
echo

count=$(printf '%s' "$data" | jq -r '(.peers // []) | length')
if [ "$count" = "0" ]; then
  echo "No other face is on the wire yet."
else
  printf '%-16s %-8s %s\n' "FACE" "STATE" "WHERE"
  printf '%s' "$data" | jq -r '(.peers // [])[] | "\(.name) \(if .present then "present" else "away" end) \(.ip // "-")"' |
    while read -r n state ip; do
      printf '%-16s %-8s %s\n' "$n" "$state" "$ip"
    done
fi

seen=$(printf '%s' "$data" | jq -r '(.seen // []) | length')
if [ "$seen" != "0" ]; then
  echo
  echo "Seen before:"
  printf '%s' "$data" | jq -r '(.seen // [])[]' | tail -5 | sed 's/^/  /'
fi
