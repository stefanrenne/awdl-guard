#!/bin/bash
set -euo pipefail

LABEL="nl.stefanrenne.awdl-guard"

sudo launchctl bootout "system/$LABEL" 2>/dev/null || true
sudo rm -f "/Library/LaunchDaemons/$LABEL.plist" /usr/local/bin/awdl-guard.sh
sudo ifconfig awdl0 up

echo "Removed. AWDL is up again."
