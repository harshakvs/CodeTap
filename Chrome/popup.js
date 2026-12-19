const ui = makePanel(document.querySelector("main"),"icon.png");
const {el,note} = ui;
let target, site, watcher, sender;
function stop() { watcher?.abort(); watcher = null; }
function settings() {
  const query = site ? "?site=" + encodeURIComponent(site.hostname) : "";
  chrome.tabs.create({url:chrome.runtime.getURL("settings.html" + query)});
}
function fallback(reason) {
  stop(); ui.manual();
  note(reason || (target ? "Check the hostname before using a code." : "Focus an empty code field and reopen CodeTap for Autofill."));
}

async function watchGmail() {
  stop();
  const abort = new AbortController();
  watcher = abort;
  const {signal} = abort;
  const timeout = setTimeout(() => { if (!signal.aborted) fallback("No matching email. Choose Gmail to try again."); },60000);
  ui.wait("Checking Gmail", sender);
  note("Looking for a recent code for up to a minute.");
  try {
    const {token} = await chrome.identity.getAuthToken({interactive:false});
    if (!token) throw Error("auth");
    while (!signal.aborted && document.visibilityState === "visible") {
      if (!await stillHere(target)) return fallback("Page changed. Reopen CodeTap.");
      const found = await latest(sender, token, signal);
      if (signal.aborted) return;
      if (found) {
        ui.ready(found.code,"Gmail",sender,found.received);
        return;
      }
      await new Promise(resolve => setTimeout(resolve, 5000));
    }
  } catch {
    if (!signal.aborted) fallback("Gmail unavailable. Check the connection in Settings.");
  } finally { clearTimeout(timeout); }
}

async function start() {
  ui.manual();
  el("auto").disabled = true;
  el("sms").disabled = el("mac").disabled = true;
  el("mac").hidden = (await chrome.runtime.getPlatformInfo()).os !== "mac";
  const [tab] = await chrome.tabs.query({active:true,currentWindow:true});
  site = siteFor(tab?.url);
  if (tab?.incognito) site = null;
  ui.target(site?.hostname || "No eligible HTTPS site",false);
  if (!site) return fallback("Open a regular HTTPS login page to enable Autofill.");
  await chrome.action.setBadgeText({tabId:tab.id,text:""});
  await chrome.action.setTitle({tabId:tab.id,title:"CodeTap · Verification codes"});
  target = await capture(tab).catch(() => null);
  ui.target(site.hostname,!!target);
  const key = "auto:" + site.hostname;
  const mailKey = "mail:" + site.hostname;
  const data = await chrome.storage.local.get([key,mailKey,"gmail"]);
  el("auto").checked = !!data[key];
  el("auto").disabled = false;
  sender = data[mailKey];
  el("gmail").textContent = data.gmail && sender ? "Gmail" : "Set up Gmail";
  if (!target) return fallback();
  el("mac").disabled = el("sms").disabled = false;
  if (senderOK(sender) && data.gmail && chrome.runtime.getManifest().oauth2) return watchGmail();
  fallback();
}
el("type").onclick = () => fallback();
el("settings").onclick = settings;
el("gmail").onclick = () => {
  if (target && sender && el("gmail").textContent === "Gmail") watchGmail();
  else settings();
};
el("mac").onclick = async () => {
  stop();
  if (target && await chrome.runtime.sendMessage({kind:"mac",tabId:target.tabId})) window.close();
};
el("sms").onclick = async () => {
  stop();
  const abort = new AbortController();
  watcher = abort;
  ui.wait("Android SMS", "Approve the request on your phone.");
  note("Only compatible, domain-bound SMS can be suggested.");
  const code = await requestSMS(target).catch(() => null);
  if (abort.signal.aborted) return;
  if (code) ui.ready(code,"Android SMS",site.hostname);
  else fallback("No SMS received. Check WebOTP support and your phone.");
};
el("fill").onclick = async () => {
  const code = ui.read();
  if (!code || !target) return;
  el("fill").disabled = true;
  if (await applyCode(target,code).catch(() => false)) window.close();
  else note("The field changed or rejected the code. Copy it or reopen CodeTap.");
};
el("auto").onchange = async () => {
  const host = site.hostname;
  const key = "auto:" + host, id = autoID(host), pattern = site.origin + "/*";
  const enabled = el("auto").checked;
  el("auto").disabled = true;
  try {
    if (enabled && !await chrome.permissions.request({origins:[pattern]})) throw Error("declined");
    const list = await chrome.scripting.getRegisteredContentScripts({ids:[id]});
    if (list.length) await chrome.scripting.unregisterContentScripts({ids:[id]});
    if (enabled) {
      await chrome.scripting.registerContentScripts([{id,matches:[pattern],js:["focus.js"],runAt:"document_idle"}]);
      await chrome.storage.local.set({[key]: true});
    } else {
      await chrome.storage.local.remove(key);
      await chrome.permissions.remove({origins:[pattern]});
    }
    note(enabled ? "Enabled. Reload this site to activate automatic prompts." : "Automatic prompts disabled.");
  } catch {
    el("auto").checked = !!(await chrome.storage.local.get(key))[key];
    note("Permission was not granted or the site is unsupported.");
  } finally {el("auto").disabled = false;}
};
window.addEventListener("pagehide",stop);
start().catch(() => fallback("Couldn’t check this page. Use Copy or try a regular HTTPS tab."));
