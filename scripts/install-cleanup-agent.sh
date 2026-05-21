#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_PATH="/Applications/Chrome Tab Context.app"
LABEL="com.bonapara.chromeTabContext.cleanup"
LAUNCH_AGENT="$HOME/Library/LaunchAgents/$LABEL.plist"

mkdir -p "$HOME/Library/LaunchAgents"
: > "$HOME/Library/Logs/$LABEL.out.log"
: > "$HOME/Library/Logs/$LABEL.err.log"

plutil -create xml1 "$LAUNCH_AGENT"
plutil -insert Label -string "$LABEL" "$LAUNCH_AGENT"
plutil -insert ProgramArguments -array "$LAUNCH_AGENT"
plutil -insert ProgramArguments.0 -string /usr/bin/open "$LAUNCH_AGENT"
plutil -insert ProgramArguments.1 -string -gj "$LAUNCH_AGENT"
plutil -insert ProgramArguments.2 -string "$APP_PATH" "$LAUNCH_AGENT"
plutil -insert ProgramArguments.3 -string --args "$LAUNCH_AGENT"
plutil -insert ProgramArguments.4 -string --cleanup-only "$LAUNCH_AGENT"
plutil -insert RunAtLoad -bool true "$LAUNCH_AGENT"
plutil -insert StartInterval -integer 86400 "$LAUNCH_AGENT"
plutil -insert StandardOutPath -string "$HOME/Library/Logs/$LABEL.out.log" "$LAUNCH_AGENT"
plutil -insert StandardErrorPath -string "$HOME/Library/Logs/$LABEL.err.log" "$LAUNCH_AGENT"

launchctl bootout "gui/$(id -u)/$LABEL" >/dev/null 2>&1 || true
launchctl bootstrap "gui/$(id -u)" "$LAUNCH_AGENT"
launchctl kickstart -k "gui/$(id -u)/$LABEL"

echo "Installed cleanup LaunchAgent: $LAUNCH_AGENT"
echo "Runs daily and deletes captures older than 7 days by default."
