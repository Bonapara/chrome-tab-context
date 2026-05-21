# Chrome Tab Context Extension

Low-overhead companion extension for `Chrome Tab Context`.

## Install

1. Open `chrome://extensions`.
2. Enable Developer mode.
3. Click `Load unpacked`.
4. Select this `extension/` folder.

Reload already-open tabs if you want the bridge available on them immediately.

## Performance Model

This extension avoids the APIs that can affect page performance:

- no Chrome debugger attachment
- no background service worker
- no polling
- no request interception
- no `console.*`, `fetch`, or `XMLHttpRequest` monkey-patching

The content script only listens for a capture request from the native app. On request, it serializes `performance.getEntriesByType("navigation")` and `performance.getEntriesByType("resource")` into the page bridge for the native app to read.

`console.json` is intentionally marked unavailable. Historical console capture requires either debugger attachment or patching page APIs, both of which are outside this low-overhead mode.
