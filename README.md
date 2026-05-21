# Chrome Tab Context

Tiny macOS utility for capturing the active Chrome tab as reusable context.

With Chrome focused, press `Caps Lock + T`. It captures the active tab into this project and copies a short prompt to the clipboard. Paste that prompt into whichever AI chat or coding agent you want.

Captures are written to:

```text
~/Library/Application Support/Chrome Tab Context/captures/
```

Each capture contains:

```text
context.md
page.txt
page.html
network.json
console.json
extension.json
metadata.json
```

`.chrome-tab-context/` and `dist/` are ignored by Git for local development compatibility.

## Optional Chrome Extension

The repo includes a companion unpacked extension in:

```text
extension/
```

Load it from `chrome://extensions` with Developer mode enabled, then choose `Load unpacked` and select the `extension/` folder.

The extension is intentionally low overhead:

- no `debugger` permission
- no background service worker
- no polling
- no console monkey-patching
- no network interception

It only installs a tiny content-script message listener on normal `http`, `https`, and `file` pages. When the native capture app runs, it asks that listener for a capture-time `performance` snapshot.

Because of that constraint, `network.json` contains browser Performance API timing/resource entries, not full DevTools Network records. `console.json` is written, but historical console output is marked unavailable in this mode. Capturing full historical console output would require debugger attachment or patching `console.*`, which this extension avoids to keep Chrome performance unaffected.

## Install

```bash
./scripts/install.sh /Applications
./scripts/install-karabiner-rule.sh
./scripts/install-cleanup-agent.sh
```

Installed pieces:

```text
/Applications/Chrome Tab Context.app
~/.config/karabiner/karabiner.json rule: Chrome: CapsLock+T copies tab context
~/Library/LaunchAgents/com.bonapara.chromeTabContext.cleanup.plist
```

The cleanup agent is optional. The app also cleans old captures when it runs.

## Permissions

Chrome may ask for Automation permission.

For page text and HTML capture, enable:

```text
Chrome > View > Developer > Allow JavaScript from Apple Events
```

Accessibility access is no longer needed. Old `applet`, hotkey app, and earlier Accessibility entries are from experiments and can be ignored or removed.

## Configuration

Defaults are intentionally plain:

```text
CHROME_TAB_CONTEXT_RETENTION_DAYS=7
CHROME_TAB_CONTEXT_MAX_CHARS=80000
CHROME_TAB_CONTEXT_MAX_HTML_CHARS=0
CHROME_TAB_CONTEXT_MAX_NETWORK_ENTRIES=250
CHROME_TAB_CONTEXT_EXTENSION_WAIT_MS=150
```

Set `CHROME_TAB_CONTEXT_MAX_HTML_CHARS` to a positive number if you want HTML truncated.
The old `CODEX_CHROME_TAB_*` names still work as compatibility aliases.
