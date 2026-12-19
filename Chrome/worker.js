importScripts("field.js");

let picking = false;
chrome.action.onClicked.addListener(async tab => {
  if (picking) return;
  const tabId = tab.id;
  const report = async (text, title) => {
    await chrome.action.setTitle({ tabId, title: "CodeSprig · " + title });
    await chrome.action.setBadgeText({ tabId, text });
    await chrome.action.setBadgeBackgroundColor({ tabId, color: text === "!" ? "#AD3D21" : "#076C51" });
  };
  picking = true;
  try {
    const url = new URL(tab.url);
    if (url.protocol !== "https:" || url.port || url.username || url.password ||
        url.hostname.length > 96 || !url.hostname.includes(".")) {
      return await report("!", "Choose a standard HTTPS site or use the menu bar.");
    }
    const nonce = crypto.randomUUID();
    const [initial] = await chrome.scripting.executeScript({
      target: { tabId }, func: useField, args: [url.origin, nonce, null]
    });
    if (!initial?.result || !initial.documentId) {
      return await report("!", "Focus an empty, single verification field. For split fields use the menu bar.");
    }
    await report("…", "Choose a code in the Mac app.");
    const response = await chrome.runtime.sendNativeMessage("io.github.harshakvs.codesprig", { host: url.hostname });
    if (!response?.code) return await report("", "Cancelled. Click to try again.");
    const current = await chrome.tabs.get(tabId);
    if (!current.active || current.url !== tab.url || current.windowId !== tab.windowId) {
      return await report("!", "Tab changed. Nothing filled.");
    }
    const [filled] = await chrome.scripting.executeScript({
      target: { tabId, documentIds: [initial.documentId] },
      func: useField, args: [url.origin, nonce, response.code]
    });
    if (!filled?.result) return await report("!", "Field changed. Nothing filled.");
    await report("✓", "Filled. Check the site before continuing.");
  } catch {
    await report("!", "Check the Mac helper setup and focus a valid field.").catch(() => {});
  } finally {
    picking = false;
  }
});
