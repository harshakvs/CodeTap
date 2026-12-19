importScripts("field.js", "target.js");

let picking = false;
async function openForSite(sender) {
  const tab = sender.tab;
  const url = siteFor(sender.url);
  if (!url || sender.frameId !== 0 || tab?.incognito || !tab?.active || sender.url !== tab.url) return;
  const key = "auto:" + url.hostname;
  if (!(await chrome.storage.local.get(key))[key]) return;
  const window = await chrome.windows.get(tab.windowId);
  if (window.focused) await chrome.action.openPopup({windowId: tab.windowId});
}

async function macPicker(tabId) {
  if (picking) return;
  picking = true;
  let badge = "!", title = "Check the Mac helper setup, then refocus the code field.";
  try {
    const tab = await chrome.tabs.get(tabId);
    const target = await capture(tab);
    if (!target) return;
    const response = await chrome.runtime.sendNativeMessage("io.github.harshakvs.codetap",
      {host: new URL(target.url).hostname});
    if (!response?.code) { badge = ""; title = "Cancelled"; return; }
    if (await applyCode(target, response.code)) { badge = "✓"; title = "Filled"; }
    else { title = "Page or field changed. Nothing filled."; }
  } catch { /* Don't log personal data or native replies. */ }
  finally {
    picking = false;
    await chrome.action.setBadgeText({tabId, text:badge}).catch(() => {});
    await chrome.action.setTitle({tabId, title:"CodeTap · " + title}).catch(() => {});
  }
}

chrome.runtime.onMessage.addListener((message, sender, respond) => {
  if (sender.id !== chrome.runtime.id) return;
  if (message?.kind === "suggest") openForSite(sender).catch(() => {});
  if (message?.kind === "mac" && sender.url === chrome.runtime.getURL("popup.html") &&
      Number.isInteger(message.tabId)) {
    macPicker(message.tabId);
    respond(true);
  }
});
