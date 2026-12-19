const el = id => document.getElementById(id);
const statusText = text => {el("status").textContent = text;};
const manifest = chrome.runtime.getManifest();
el("ext").textContent = chrome.runtime.id;
el("install").hidden = !!manifest.oauth2;
el("auth").hidden = !manifest.oauth2;
el("site").value = new URL(location.href).searchParams.get("site") || "";
el("download").onclick = () => {
  const id = el("client").value.trim();
  if (!/^\d+-[a-z0-9_-]+\.apps\.googleusercontent\.com$/i.test(id)) return statusText("Enter a valid Chrome Extension client ID.");
  const configured = {...manifest, permissions:[...new Set([...manifest.permissions,"identity"])],
    host_permissions:["https://gmail.googleapis.com/*"],oauth2:{client_id:id,scopes:[SCOPE]}};
  const link = document.createElement("a");
  link.href = URL.createObjectURL(new Blob([JSON.stringify(configured,null,2)+"\n"],{type:"application/json"}));
  link.download = "manifest.json";
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href),2000);
  statusText("Replace manifest.json in the Chrome folder, then reload the extension.");
};
async function refresh() {
  const data = await chrome.storage.local.get(null);
  el("account").textContent = data.gmail ? "Gmail lookup enabled for the paired sites below." : "Gmail is disconnected.";
  el("disconnect").disabled = !data.gmail;
  el("connect").textContent = data.gmail ? "Reconnect Gmail" : "Connect Gmail";
  el("rules").replaceChildren();
  for (const key of Object.keys(data).filter(k=>k.startsWith("mail:"))) {
    const row=document.createElement("div"), remove=document.createElement("button");
    row.textContent=key.slice(5)+"  ←  "+data[key];
    remove.textContent="Remove"; remove.className="btn";
    remove.onclick=async()=>{await chrome.storage.local.remove(key);statusText("Pairing removed.");refresh();};
    row.append(remove);el("rules").append(row);
  }
}
el("connect").onclick = async () => {
  try {
    const granted = await chrome.identity.getAuthToken({interactive:true});
    if (!granted.token || (granted.grantedScopes && !granted.grantedScopes.includes(SCOPE))) throw Error("declined");
    await chrome.storage.local.set({gmail:true}); statusText("Connected. Open CodeTap on your login page."); refresh();
  } catch {statusText("Google sign-in failed. Check the client ID, extension ID and testing account.");}
};
el("disconnect").onclick = async () => {
  await chrome.storage.local.remove("gmail");
  await chrome.identity.clearAllCachedAuthTokens();
  statusText("Disconnected. Revoke the Google grant in your Google Account to remove access completely.");
  refresh();
};
el("pair").onsubmit = async event => {
  event.preventDefault();
  const site=el("site").value.trim().toLowerCase(), sender=el("sender").value.trim().toLowerCase();
  if (siteFor("https://"+site)?.hostname !== site || !senderOK(sender)) return statusText("Use the exact login hostname and full sender address.");
  await chrome.storage.local.set({["mail:"+site]:sender});
  statusText("Saved pairing for " + site + "."); refresh();
};
chrome.storage.local.setAccessLevel({accessLevel:"TRUSTED_CONTEXTS"}).then(refresh);
