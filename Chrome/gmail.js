// No polling service. Only a visible, short-lived CodeTap popup calls this.
const SCOPE = "https://www.googleapis.com/auth/gmail.readonly";
const MAIL_API = "https://gmail.googleapis.com/gmail/v1/users/me/messages";
function senderOK(value) {
  return typeof value === "string" && value.length < 200 &&
    /^[a-z0-9][a-z0-9._+-]*@[a-z0-9-]+(?:\.[a-z0-9-]+)*\.[a-z]{2,63}$/.test(value);
}

function codeFromText(text) {
  if (typeof text !== "string" || text.length > 4096) return null;
  const normalized = text.replace(/&#(?:39|x27);|&(?:amp|quot|lt|gt|nbsp);/gi, " ").trim();
  if (/^[0-9]{2,5}[- ][0-9]{2,5}$/.test(normalized)) return normalized.replace(/[ -]/g,"");
  if (/^[a-z0-9]{4,10}$/i.test(normalized) && /[0-9]/.test(normalized)) return normalized;
  if (!/\b(otp|code|passcode|pin|verification|one.time password)\b/i.test(normalized)) return null;
  const matches = normalized.match(/(?<![\w])(?:\d{3}[ -]\d{3}|\d{4,8})(?![\w])/g) || [];
  const unique = new Set(matches.map(c => c.replace(/[ -]/g,"")));
  return unique.size === 1 ? [...unique][0] : null;
}

function fromMessage(message, sender, now = Date.now()) {
  const received = Number(message?.internalDate);
  if (!senderOK(sender) || !Number.isFinite(received) || received > now || now - received >= 120000) return null;
  const headers = message.payload?.headers;
  if (!Array.isArray(headers)) return null;
  const values = name => headers.filter(h => h.name?.toLowerCase() === name).map(h => h.value || "");
  const from = values("from");
  if (from.length !== 1) return null;
  const addr = from[0].trim().toLowerCase().match(/^(?:[^<>,]*<([^<>]+)>|([^<>,]+))$/);
  if ((addr?.[1] || addr?.[2]) !== sender) return null;
  // Require the leading Authentication-Results entry to report aligned DMARC.
  const results = values("authentication-results")[0] || "";
  const auth = results.match(/(?:^|;)\s*dmarc=pass\b[^;]*?\bheader\.from=([\w.-]+)(?=\s|;|$)/i);
  if (!/^\s*mx\.google\.com\s*;/i.test(results) || auth?.[1]?.toLowerCase() !== sender.split("@")[1]) return null;
  const text = [...values("subject"), message.snippet || ""].join(" ");
  if (!/\b(otp|code|passcode|verification|one.time password)\b/i.test(text)) return null;
  const code = codeFromText(text);
  return code && /^\d{4,8}$/.test(code) ? {code, received} : null;
}

async function latest(sender, token, signal) {
  if (!senderOK(sender) || !token) throw Error("setup");
  async function get(path, params) {
    const url = new URL(MAIL_API + path);
    url.search = new URLSearchParams(params);
    const response = await fetch(url, {
      headers: {Authorization: "Bearer " + token}, credentials: "omit",
      cache: "no-store", redirect: "error", referrerPolicy: "no-referrer", signal
    });
    if (response.status === 401) {
      await chrome.identity.removeCachedAuthToken({token});
      throw Error("auth");
    }
    if (!response.ok) throw Error("gmail");
    return response.json();
  }
  const since = Math.floor((Date.now() - 120000) / 1000);
  const result = await get("", {q: "from:" + sender + " after:" + since, labelIds:"INBOX",
    maxResults: 1, fields: "messages(id)"});
  const id = result.messages?.[0]?.id;
  if (!id || !/^[a-z0-9_-]+$/i.test(id)) return null;
  const message = await get("/" + id, {format:"full", fields:"internalDate,snippet,payload(headers)"});
  return fromMessage(message, sender);
}
