#!/bin/bash
# awdl-guard: keeps AWDL (awdl0) down while a given app (default: PXPlay) runs,
# and brings it back up when that app quits.
# Runs as root via the LaunchDaemon nl.stefanrenne.awdl-guard.

APP="${APP_NAME:-PXPlay}"
IFACE="awdl0"
guarding=0

log() { /usr/bin/logger -t awdl-guard "$*"; }

awdl_up() { /sbin/ifconfig "$IFACE" 2>/dev/null | /usr/bin/head -1 | /usr/bin/grep -q '<UP'; }

app_running() { /usr/bin/pgrep -qix "$APP"; }

restore() {
  if [ "$guarding" -eq 1 ]; then
    /sbin/ifconfig "$IFACE" up && log "AWDL up (guard stopped)"
  fi
  exit 0
}
trap restore TERM INT

log "started, watching for '$APP'"

while true; do
  if app_running; then
    if [ "$guarding" -eq 0 ]; then
      guarding=1
      log "'$APP' started, AWDL down"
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
      log "'$APP' quit, AWDL up"
    fi
    /bin/sleep 2
  fi
done
