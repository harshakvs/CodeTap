// A target is local to one popup session. No code enters the page until approval.
function siteFor(raw) {
  try {
    const url = new URL(raw);
    if (url.protocol !== "https:" || url.port || url.username || url.password ||
        url.hostname.length > 96 || !/^[a-z0-9-]+(?:\.[a-z0-9-]+)*\.[a-z]{2,63}$/.test(url.hostname)) return null;
    return url;
  } catch { return null; }
}

async function capture(tab) {
  const url = siteFor(tab?.url);
  if (!url || tab.incognito || !tab.active) return null;
  const nonce = crypto.randomUUID();
  const [initial] = await chrome.scripting.executeScript({
    target: {tabId: tab.id}, func: useField, args: [url.origin, nonce, null]
  });
  if (!initial?.result || !initial.documentId) return null;
  return { tabId: tab.id, windowId: tab.windowId, url: tab.url, nonce, doc: initial.documentId };
}

async function stillHere(target) {
  const current = await chrome.tabs.get(target.tabId);
  return current.active && current.url === target.url && current.windowId === target.windowId;
}

async function applyCode(target, code) {
  if (!target || typeof code !== "string" || !/^[a-z0-9]{4,10}$/i.test(code) || !await stillHere(target)) return false;
  const [result] = await chrome.scripting.executeScript({
    target: {tabId: target.tabId, documentIds: [target.doc]},
    func: useField, args: [new URL(target.url).origin, target.nonce, code]
  });
  return result?.result === true;
}

async function requestSMS(target) {
  if (!target || !await stillHere(target)) return null;
  const [reply] = await chrome.scripting.executeScript({
    target: {tabId: target.tabId, documentIds: [target.doc]},
    func: async (nonce) => {
      const ticket = globalThis.codeTapPending;
      if (!ticket || ticket.nonce !== nonce || document.activeElement !== ticket.field ||
          ticket.url !== location.href || !("OTPCredential" in window)) return null;
      try {
        const result = await navigator.credentials.get({otp: {transport: ["sms"]}, signal: AbortSignal.timeout(45000)});
        if (document.activeElement === ticket.field && ticket.url === location.href) return result?.code || null;
      } catch { /* unsupported, cancelled or timed out */ }
      return null;
    }, args: [target.nonce]
  });
  return reply?.result;
}

function autoID(hostname) { return "prompt-" + hostname.replaceAll("-", "--").replaceAll(".", "-dot-"); }
