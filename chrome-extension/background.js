let ws = null;
let currentTab = null;
let tabStartTime = Date.now();
const WS_URL = "ws://127.0.0.1:5005";

// Establish and maintain local WebSocket connection
function connectAgent() {
  if (ws && (ws.readyState === WebSocket.OPEN || ws.readyState === WebSocket.CONNECTING)) {
    return;
  }

  ws = new WebSocket(WS_URL);

  ws.onopen = () => {
    console.log("Successfully connected to local Rust Agent WS Bridge.");
  };

  ws.onclose = () => {
    console.log("WebSocket bridge closed. Retrying in 10s...");
    setTimeout(connectAgent, 10000);
  };

  ws.onerror = (err) => {
    console.error("WebSocket connection error:", err);
  };
}

// Initial connection
connectAgent();

// Check and send previous tab duration
function flushCurrentTab() {
  if (!currentTab || !currentTab.url) return;

  const now = Date.now();
  const durationMs = now - tabStartTime;
  const durationSec = Math.floor(durationMs / 1000);

  if (durationSec > 0) {
    const url = currentTab.url;
    // Basic domain extraction
    let domain = "Unknown";
    try {
      const parsed = new URL(url);
      domain = parsed.hostname;
      
      // Exclude system pages and localhost tracking
      if (domain === "localhost" || domain === "127.0.0.1" || url.startsWith("chrome://") || url.startsWith("chrome-extension://")) {
        return;
      }
    } catch (e) {
      return; // Skip invalid URLs
    }

    const payload = {
      browser_name: "Chrome",
      url: url,
      domain: domain,
      page_title: currentTab.title || "",
      start_time: new Date(tabStartTime).toISOString(),
      end_time: new Date(now).toISOString(),
      duration_seconds: durationSec
    };

    if (ws && ws.readyState === WebSocket.OPEN) {
      ws.send(JSON.stringify(payload));
    }
  }
}

// Tab switches
chrome.tabs.onActivated.addListener(activeInfo => {
  chrome.tabs.get(activeInfo.tabId, (tab) => {
    if (chrome.runtime.lastError) return;
    flushCurrentTab();
    currentTab = tab;
    tabStartTime = Date.now();
    connectAgent(); // Keep socket active
  });
});

// URL/Title changes on tabs
chrome.tabs.onUpdated.addListener((tabId, changeInfo, tab) => {
  if (tab.active && (changeInfo.url || changeInfo.title)) {
    flushCurrentTab();
    currentTab = tab;
    tabStartTime = Date.now();
    connectAgent();
  }
});
