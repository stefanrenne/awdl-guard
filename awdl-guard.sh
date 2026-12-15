#!/bin/bash
# awdl-guard: keeps AWDL (awdl0) down while a game-streaming app runs
# (default: PXPlay, Sony's PS Remote Play ("RemotePlay") or chiaki-ng ("chiaki")), and brings it back up when it quits.
# Runs as root via the LaunchDaemon nl.stefanrenne.awdl-guard.
#
# APP_NAMES is a comma-separated list. Each entry is either:
#   - a process name, matched exactly and case-insensitively (e.g. "PXPlay"), or
#   - an entry containing "/", matched case-insensitively against the full
#     command line (e.g. "RemotePlay.app/Contents/MacOS/"). This catches an
#     app bundle whatever its executable is called.
# APP_NAME (single entry) is still honoured for older plists.

APPS="${APP_NAMES:-${APP_NAME:-PXPlay,RemotePlay,chiaki}}"
IFACE="awdl0"
guarding=0
active=""

log() { /usr/bin/logger -t awdl-guard "$*"; }

awdl_up() { /sbin/ifconfig "$IFACE" 2>/dev/null | /usr/bin/head -1 | /usr/bin/grep -q '<UP'; }

# Sets $active to the first running entry; returns 1 if none runs.
app_running() {
  local entry
  IFS=',' read -ra entries <<< "$APPS"
  for entry in "${entries[@]}"; do
    # trim surrounding whitespace
    entry="${entry#"${entry%%[![:space:]]*}"}"
    entry="${entry%"${entry##*[![:space:]]}"}"
    [ -z "$entry" ] && continue
    if [[ "$entry" == */* ]]; then
      /usr/bin/pgrep -qif -- "$entry" && { active="$entry"; return 0; }
    else
      /usr/bin/pgrep -qix -- "$entry" && { active="$entry"; return 0; }
    fi
  done
  return 1
}

restore() {
  if [ "$guarding" -eq 1 ]; then
    /sbin/ifconfig "$IFACE" up && log "AWDL up (guard stopped)"
  fi
  exit 0
}
trap restore TERM INT

log "started, watching for: $APPS"

while true; do
  if app_running; then
    if [ "$guarding" -eq 0 ]; then
      guarding=1
      log "'$active' started, AWDL down"
    fi
    # macOS re-enables AWDL on its own within seconds, so keep forcing it down.
    if awdl_up; then
      /sbin/ifconfig "$IFACE" down
    fi
    /bin/sleep 0.5
  else
    if [ "$guarding" -eq 1 ]; then
      guarding=0
      /sbin/ifconfig "$IFACE" up
      log "'$active' quit, AWDL up"
    fi
    /bin/sleep 2
  fi
done
