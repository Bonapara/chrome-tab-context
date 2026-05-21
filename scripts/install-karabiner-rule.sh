#!/usr/bin/env bash
set -euo pipefail

CONFIG="$HOME/.config/karabiner/karabiner.json"
APP_PATH="/Applications/Chrome Tab Context.app"
OLD_DESCRIPTION="Chrome: CapsLock+T copies tab context for Codex"
DESCRIPTION="Chrome: CapsLock+T copies tab context"
COMMAND="/usr/bin/open -gj '$APP_PATH'"

if [[ ! -f "$CONFIG" ]]; then
  echo "Missing Karabiner config: $CONFIG" >&2
  exit 1
fi

if [[ ! -d "$APP_PATH" ]]; then
  echo "Missing sender app: $APP_PATH" >&2
  echo "Run ./scripts/install.sh /Applications first." >&2
  exit 1
fi

backup="$CONFIG.backup-chrome-tab-context-$(date -u +%Y%m%dT%H%M%SZ)"
tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT

cp "$CONFIG" "$backup"

jq --arg description "$DESCRIPTION" --arg old_description "$OLD_DESCRIPTION" --arg command "$COMMAND" '
  def capture_rule:
    {
      "description": $description,
      "manipulators": [
        {
          "type": "basic",
          "from": {
            "key_code": "t",
            "modifiers": {
              "optional": ["any"]
            }
          },
          "to": [
            {
              "shell_command": $command
            }
          ],
          "conditions": [
            {
              "type": "variable_if",
              "name": "caps_lock pressed",
              "value": 1
            },
            {
              "type": "variable_if",
              "name": "raycast_sublayer_r",
              "value": 0
            },
            {
              "type": "frontmost_application_if",
              "bundle_identifiers": ["^com\\.google\\.Chrome$"]
            }
          ]
        }
      ]
    };

  .profiles |= map(
    if .selected == true then
      .complex_modifications.rules =
        ((.complex_modifications.rules // [])
          | map(select(.description != $description and .description != $old_description))
          + [capture_rule])
    else
      .
    end
  )
' "$CONFIG" > "$tmp"

jq empty "$tmp"
mv "$tmp" "$CONFIG"
trap - EXIT

echo "Installed Karabiner rule: $DESCRIPTION"
echo "Shortcut: with Chrome focused, hold Caps Lock and press T"
echo "Backup: $backup"
