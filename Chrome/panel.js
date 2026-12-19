// The extension and offline demo render this same panel. Dynamic strings are
// assigned using textContent. Never treat an email or URL as HTML.
function makePanel(root, icon) {
  const svg = path => '<svg aria-hidden="true" width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">' + path + '</svg>';
  const copy = svg('<rect x="8" y="8" width="13" height="13" rx="3"/><path d="M4 15H3V3h12v1"/>');
  const arrow = svg('<path d="M4 12h15m-6-6 6 6-6 6"/>');
  const lock = svg('<rect x="5" y="10" width="14" height="11" rx="3"/><path d="M8 10V7a4 4 0 0 1 8 0v3"/>');
  const settings = svg('<path d="M3 7h5m4 0h9M3 17h10m4 0h4"/><circle cx="10" cy="7" r="2"/><circle cx="15" cy="17" r="2"/>');
  root.classList.add("panel");
  root.innerHTML = `
    <div class="heading"><div class="brand"><img alt="">CodeTap</div>
      <button id="settings" class="iconbtn" aria-label="Settings" title="Settings">${settings}</button></div>
    <div class="site">${lock}<span id="host"></span></div>
    <section class="ticket">
      <div class="between"><span class="source"><i class="pip"></i><span id="source"></span></span><span id="age"></span></div>
      <output id="digits" aria-live="polite"></output>
      <input id="manual" autocomplete="one-time-code" inputmode="text" aria-label="Verification code" placeholder="Enter or paste a code" maxlength="4096" spellcheck="false">
      <div id="detail"></div>
      <div class="controls"><button id="copy" class="btn">${copy} Copy</button>
        <button id="fill" class="btn main">Autofill ${arrow}</button></div>
    </section>
    <div class="note" role="status" id="note"></div>
    <div class="tools">
      <button id="gmail" class="tool">Gmail</button>
      <button id="mac" class="tool">Mac helper</button>
      <button id="sms" class="tool">Android SMS</button>
      <button id="type" class="tool">Paste</button>
    </div>
    <label class="auto"><input type="checkbox" id="auto"> Open automatically on this site</label>`;
  root.querySelector("img").src = icon;
  const el = id => root.querySelector("#" + id);
  let value = "", timer, allow = false, expires = 0;
  const note = message => {el("note").textContent = message;};
  function controls() {
    el("copy").disabled = !value;
    el("fill").disabled = !value || !allow;
  }
  function reset(mode, source, detail) {
    clearInterval(timer);
    value = ""; expires = 0;
    el("manual").value = "";
    el("manual").hidden = mode !== "manual";
    el("digits").hidden = mode === "manual";
    el("digits").textContent = "••• •••";
    el("digits").classList.remove("small");
    el("source").textContent = source;
    el("detail").textContent = detail;
    el("age").textContent = "";
    root.classList.toggle("waiting",mode === "wait");
    note(""); controls();
  }
  function manual(hint = "Use a system suggestion or paste a message.") {
    reset("manual", "Verification code", hint);
    el("manual").focus();
  }
  function ready(code, source, detail, received = Date.now()) {
    if (!/^[a-z0-9]{4,10}$/i.test(code)) return manual();
    reset("ready", source, detail);
    value = code;
    expires = received + 120000;
    el("digits").textContent = code.length === 6 ? code.slice(0,3)+" "+code.slice(3) : code;
    el("digits").classList.toggle("small",code.length > 8);
    note("Check the site above before sharing your code.");
    function tick() {
      if (Date.now() >= expires) return manual("Suggestion expired. Request a fresh code.");
      const seconds = Math.max(0, Math.floor((Date.now()-received)/1000));
      el("age").textContent = seconds < 5 ? "Just now" : seconds + "s ago";
    }
    controls(); timer = setInterval(tick,1000); tick();
  }
  function read() {
    if (expires && Date.now() >= expires) manual("Suggestion expired. Request a fresh code.");
    return value;
  }
  el("manual").oninput = () => {
    value = codeFromText(el("manual").value) || "";
    if (value && el("manual").value !== value) el("manual").value = value;
    controls();
  };
  el("copy").onclick = async () => {
    const code = read();
    if (!code) return;
    try { await navigator.clipboard.writeText(code); note("Copied. Paste it only on the intended site."); }
    catch { note("Clipboard unavailable. Select the displayed code to copy it."); }
  };
  el("type").onclick = () => manual();
  return {el, note, manual, ready, read, wait:(source,detail) => reset("wait",source,detail),
    target: (host, valid) => { el("host").textContent = host; allow = valid; controls(); }};
}
