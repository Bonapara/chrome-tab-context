#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC="$ROOT_DIR/src/chrome-tab-context.jxa"
SWIFT_SRC="$ROOT_DIR/src/sender.swift"
DIST_DIR="$ROOT_DIR/dist"
APP_NAME="Chrome Tab Context.app"
APP_PATH="$DIST_DIR/$APP_NAME"
BUNDLE_ID="com.bonapara.chromeTabContext"
EXECUTABLE_NAME="ChromeTabContext"
INSTALL_DIR="${1:-/Applications}"
INSTALL_PATH="$INSTALL_DIR/$APP_NAME"
TMP_DIR="$(mktemp -d)"
TMP_APP="$TMP_DIR/$APP_NAME"
trap 'rm -rf "$TMP_DIR"' EXIT

if [[ ! -f "$SRC" ]]; then
  echo "Missing source file: $SRC" >&2
  exit 1
fi
if [[ ! -f "$SWIFT_SRC" ]]; then
  echo "Missing source file: $SWIFT_SRC" >&2
  exit 1
fi

mkdir -p "$DIST_DIR"
mkdir -p "$TMP_APP/Contents/MacOS" "$TMP_APP/Contents/Resources"

swiftc -framework Cocoa -framework OSAKit "$SWIFT_SRC" -o "$TMP_APP/Contents/MacOS/$EXECUTABLE_NAME"
chmod +x "$TMP_APP/Contents/MacOS/$EXECUTABLE_NAME"
cp "$SRC" "$TMP_APP/Contents/Resources/chrome-tab-context.jxa"

plutil -create xml1 "$TMP_APP/Contents/Info.plist"
plutil -insert CFBundleDevelopmentRegion -string en_US "$TMP_APP/Contents/Info.plist"
plutil -insert CFBundleExecutable -string "$EXECUTABLE_NAME" "$TMP_APP/Contents/Info.plist"
plutil -insert CFBundleIdentifier -string "$BUNDLE_ID" "$TMP_APP/Contents/Info.plist"
plutil -insert CFBundleName -string "Chrome Tab Context" "$TMP_APP/Contents/Info.plist"
plutil -insert CFBundlePackageType -string APPL "$TMP_APP/Contents/Info.plist"
plutil -insert CFBundleShortVersionString -string "1.0" "$TMP_APP/Contents/Info.plist"
plutil -insert LSUIElement -bool true "$TMP_APP/Contents/Info.plist"
plutil -insert NSAppleEventsUsageDescription -string "Chrome Tab Context reads the active Chrome tab and copies a context prompt." "$TMP_APP/Contents/Info.plist"
xattr -cr "$TMP_APP" >/dev/null 2>&1 || true
codesign --force --sign - "$TMP_APP" >/dev/null

rm -rf "$APP_PATH"
ditto "$TMP_APP" "$APP_PATH"
xattr -cr "$APP_PATH" >/dev/null 2>&1 || true

mkdir -p "$INSTALL_DIR"
rm -rf "$INSTALL_PATH"
ditto "$APP_PATH" "$INSTALL_PATH"
xattr -cr "$INSTALL_PATH" >/dev/null 2>&1 || true

echo "Built: $APP_PATH"
echo "Installed: $INSTALL_PATH"
echo
echo "First-run notes:"
echo "- Chrome may ask for Automation permission."
echo "- If page text is empty, enable Chrome > View > Developer > Allow JavaScript from Apple Events."
