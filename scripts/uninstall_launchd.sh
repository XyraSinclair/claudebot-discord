#!/usr/bin/env bash
# Uninstall the claudebot launchd LaunchAgent.

set -euo pipefail

LABEL="com.xyra.claudebot"
DOMAIN="gui/$(id -u)"
TARGET="$HOME/Library/LaunchAgents/$LABEL.plist"

if launchctl print "$DOMAIN/$LABEL" >/dev/null 2>&1; then
  echo "Unloading $LABEL..."
  launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true
fi

if [[ -f "$TARGET" ]]; then
  rm -f "$TARGET"
  echo "Removed $TARGET"
else
  echo "No plist found at $TARGET (already uninstalled?)"
fi

echo "Done. Any python processes spawned by run.py will exit on their own;"
echo "if you want to kill them immediately, run: python scripts/nuke_and_restart.py --kill"
