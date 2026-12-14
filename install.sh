#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

LABEL="nl.stefanrenne.awdl-guard"
PLIST="/Library/LaunchDaemons/$LABEL.plist"
SCRIPT="/usr/local/bin/awdl-guard.sh"

sudo install -d -o root -g wheel /usr/local/bin
sudo install -m 755 -o root -g wheel awdl-guard.sh "$SCRIPT"
sudo install -m 644 -o root -g wheel "$LABEL.plist" "$PLIST"

# Downloaded files carry quarantine/provenance attributes that make bootstrap fail with error 5.
sudo xattr -c "$PLIST" "$SCRIPT"

sudo launchctl enable "system/$LABEL"
if sudo launchctl bootout "system/$LABEL" 2>/dev/null; then
  sleep 2  # bootout is asynchronous; bootstrapping too soon also returns error 5
fi
sudo launchctl bootstrap system "$PLIST"

sudo launchctl print "system/$LABEL" | grep -E "^\s*(state|pid) =" | head -2

echo "Installed. Follow the log with:"
echo "  log stream --predicate 'process == \"logger\"' --style compact"
