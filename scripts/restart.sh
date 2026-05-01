#!/usr/bin/env bash
# Restart claudebot. Mac-native equivalent of the upstream restart.ps1.
#
# Strategy:
#   1. If the launchd agent is loaded, kickstart it (cleanest restart, launchd
#      reaps any stale child processes for us).
#   2. Otherwise fall back to nuke_and_restart.py (works in dev / one-off runs).

set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LABEL="com.xyra.claudebot"
DOMAIN="gui/$(id -u)"

if launchctl print "$DOMAIN/$LABEL" >/dev/null 2>&1; then
  echo "launchd agent is loaded — kickstarting..."
  launchctl kickstart -k "$DOMAIN/$LABEL"
  echo "Done. Tail the logs with:"
  echo "  tail -f $PROJECT_ROOT/logs/launchd.{out,err}.log"
else
  echo "launchd agent is not loaded — falling back to nuke_and_restart.py..."
  cd "$PROJECT_ROOT"
  if [[ -x ".venv/bin/python" ]]; then
    PYTHON=".venv/bin/python"
  else
    PYTHON="python3.13"
  fi
  exec "$PYTHON" scripts/nuke_and_restart.py "$@"
fi
