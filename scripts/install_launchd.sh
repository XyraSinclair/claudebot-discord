#!/usr/bin/env bash
# Install claudebot as a launchd LaunchAgent.
#
# This auto-starts run.py at login and restarts it on crash. It is the Mac
# equivalent of the Windows Scheduled Task that the upstream repo uses.
#
# Idempotent: re-running this updates the plist in place. To uninstall, run
# scripts/uninstall_launchd.sh.

set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMPLATE="$PROJECT_ROOT/scripts/com.xyra.claudebot.plist.template"
TARGET_DIR="$HOME/Library/LaunchAgents"
TARGET="$TARGET_DIR/com.xyra.claudebot.plist"
LABEL="com.xyra.claudebot"
DOMAIN="gui/$(id -u)"

if [[ ! -f "$TEMPLATE" ]]; then
  echo "error: template not found at $TEMPLATE" >&2
  exit 1
fi

# Ensure venv exists (create if missing — uv is fast enough that this is fine).
VENV_PYTHON="$PROJECT_ROOT/.venv/bin/python"
if [[ ! -x "$VENV_PYTHON" ]]; then
  echo "no .venv found — creating one with uv (this may take a minute)..."
  if ! command -v uv >/dev/null 2>&1; then
    echo "error: uv is required. Install with: curl -LsSf https://astral.sh/uv/install.sh | sh" >&2
    exit 1
  fi
  cd "$PROJECT_ROOT"
  uv sync
fi

# Capture the user's interactive PATH so launchd can find the `claude` CLI and
# anything else the bot shells out to.
USER_PATH="${PATH:-/usr/bin:/bin:/usr/sbin:/sbin}"
# Ensure standard Homebrew + ~/.local/bin paths are present even if PATH was
# trimmed when this script was invoked from a non-login shell.
for p in /opt/homebrew/bin /usr/local/bin "$HOME/.local/bin"; do
  case ":$USER_PATH:" in
    *":$p:"*) : ;;
    *) USER_PATH="$p:$USER_PATH" ;;
  esac
done

mkdir -p "$TARGET_DIR" "$PROJECT_ROOT/logs"

# Render the template. Use sed with | as delimiter to avoid escaping / in paths.
sed \
  -e "s|__VENV_PYTHON__|$VENV_PYTHON|g" \
  -e "s|__PROJECT_ROOT__|$PROJECT_ROOT|g" \
  -e "s|__PATH__|$USER_PATH|g" \
  -e "s|__HOME__|$HOME|g" \
  "$TEMPLATE" > "$TARGET"

echo "Wrote $TARGET"

# Reload: bootout if already loaded, then bootstrap.
if launchctl print "$DOMAIN/$LABEL" >/dev/null 2>&1; then
  echo "Unloading existing agent..."
  launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true
fi

echo "Loading agent..."
launchctl bootstrap "$DOMAIN" "$TARGET"
launchctl enable "$DOMAIN/$LABEL"

echo
echo "Installed. Agent label: $LABEL"
echo
echo "Useful commands:"
echo "  Status:    launchctl print $DOMAIN/$LABEL | head -40"
echo "  Restart:   launchctl kickstart -k $DOMAIN/$LABEL"
echo "  Stop:      launchctl bootout $DOMAIN/$LABEL"
echo "  Logs:      tail -f $PROJECT_ROOT/logs/launchd.{out,err}.log"
echo
echo "If the bot does not connect to Discord, check:"
echo "  1. .env has DISCORD_TOKEN (or DISCORD_XYRA_MAC1_BOT_TOKEN) set"
echo "  2. logs/launchd.err.log for startup errors"
echo "  3. logs/claudebot.log for Discord-side errors"
