(() => {
  if (window.__chromeTabContextBridgeLoaded) {
    return;
  }
  window.__chromeTabContextBridgeLoaded = true;

  const BRIDGE_ID = "__chrome_tab_context_extension_state";
  const REQUEST_TYPE = "chromeTabContext.captureDiagnostics";
  const MAX_NETWORK_ENTRIES = 250;
  const MAX_TEXT_LENGTH = 4000;
  const SENSITIVE_QUERY_RE = /(^|[_-])(access[_-]?token|auth|code|credential|jwt|key|password|secret|session|signature|token)([_-]|$)/i;

  function ensureBridgeNode() {
    let node = document.getElementById(BRIDGE_ID);
    if (node) {
      return node;
    }

    node = document.createElement("script");
    node.id = BRIDGE_ID;
    node.type = "application/json";
    node.setAttribute("data-owner", "chrome-tab-context");

    const parent = document.head || document.documentElement || document.body;
    if (parent) {
      parent.appendChild(node);
    }
    return node;
  }

  function truncate(value, maxLength = MAX_TEXT_LENGTH) {
    const text = String(value ?? "");
    if (text.length <= maxLength) {
      return text;
    }
    return `${text.slice(0, maxLength)}\n[truncated]`;
  }

  function redactUrl(rawUrl) {
    const value = String(rawUrl || "");
    if (!value) {
      return "";
    }

    try {
      const url = new URL(value, window.location.href);
      for (const key of [...url.searchParams.keys()]) {
        if (SENSITIVE_QUERY_RE.test(key)) {
          url.searchParams.set(key, "[redacted]");
        }
      }
      return truncate(url.toString(), 2000);
    } catch (_error) {
      return truncate(value, 2000);
    }
  }

  function numberOrNull(value) {
    return Number.isFinite(value) ? Number(value) : null;
  }

  function entryToJson(entry) {
    return {
      name: redactUrl(entry.name),
      entry_type: entry.entryType || "",
      initiator_type: entry.initiatorType || "",
      start_time_ms: numberOrNull(entry.startTime),
      duration_ms: numberOrNull(entry.duration),
      fetch_start_ms: numberOrNull(entry.fetchStart),
      domain_lookup_start_ms: numberOrNull(entry.domainLookupStart),
      domain_lookup_end_ms: numberOrNull(entry.domainLookupEnd),
      connect_start_ms: numberOrNull(entry.connectStart),
      connect_end_ms: numberOrNull(entry.connectEnd),
      request_start_ms: numberOrNull(entry.requestStart),
      response_start_ms: numberOrNull(entry.responseStart),
      response_end_ms: numberOrNull(entry.responseEnd),
      transfer_size: numberOrNull(entry.transferSize),
      encoded_body_size: numberOrNull(entry.encodedBodySize),
      decoded_body_size: numberOrNull(entry.decodedBodySize),
      next_hop_protocol: entry.nextHopProtocol || "",
      render_blocking_status: entry.renderBlockingStatus || "",
      response_status: numberOrNull(entry.responseStatus)
    };
  }

  function collectNetworkSnapshot() {
    const navigation = performance.getEntriesByType("navigation").map(entryToJson);
    const resources = performance.getEntriesByType("resource").slice(-MAX_NETWORK_ENTRIES).map(entryToJson);

    return {
      available: true,
      source: "performance_api",
      captured_at: new Date().toISOString(),
      time_origin: Number.isFinite(performance.timeOrigin)
        ? new Date(performance.timeOrigin).toISOString()
        : "",
      navigation,
      resources,
      count: navigation.length + resources.length,
      truncated_to_last: MAX_NETWORK_ENTRIES
    };
  }

  function collectConsoleSnapshot() {
    return {
      available: false,
      source: "none",
      entries: [],
      reason: "Console history is not captured in low-overhead mode. Capturing historical console output requires debugger attachment or console monkey-patching, both of which can affect page performance."
    };
  }

  function buildSnapshot(requestId) {
    return {
      available: true,
      request_id: requestId,
      extension: {
        name: chrome.runtime.getManifest().name,
        version: chrome.runtime.getManifest().version,
        mode: "low_overhead_capture_time_snapshot"
      },
      page: {
        title: document.title || "",
        url: redactUrl(window.location.href)
      },
      captured_at: new Date().toISOString(),
      network: collectNetworkSnapshot(),
      console: collectConsoleSnapshot()
    };
  }

  function writeSnapshot(snapshot) {
    const node = ensureBridgeNode();
    if (!node) {
      return;
    }
    node.textContent = JSON.stringify(snapshot);
  }

  function handleCaptureRequest(event) {
    if (event.source !== window || !event.data || event.data.type !== REQUEST_TYPE) {
      return;
    }

    try {
      writeSnapshot(buildSnapshot(String(event.data.requestId || "")));
    } catch (error) {
      writeSnapshot({
        available: false,
        request_id: String(event.data.requestId || ""),
        reason: "capture_failed",
        error: String(error && error.message ? error.message : error),
        captured_at: new Date().toISOString()
      });
    }
  }

  window.addEventListener("message", handleCaptureRequest, { passive: true });
})();
