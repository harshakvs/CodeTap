// Runs in Chrome's isolated world. The first pass remembers exact DOM nodes.
// The approval pass requires the same document, URL, inputs and focus.
function useField(origin, nonce, code) {
  if (self !== top || location.origin !== origin || document.visibilityState !== "visible") return false;
  const field = document.activeElement;
  function eligible(input) {
    if (!(input instanceof HTMLInputElement) || input.disabled || input.readOnly || input.value ||
        !["text", "tel", "number"].includes(input.type)) return false;
    const box = input.getBoundingClientRect();
    const style = getComputedStyle(input);
    return box.width >= 16 && box.height >= 12 && style.visibility === "visible" && Number(style.opacity) !== 0 &&
      document.elementFromPoint(box.x + box.width / 2, box.y + box.height / 2) === input;
  }
  if (!eligible(field)) return false;
  const description = [field.name, field.id, field.placeholder, field.getAttribute("aria-label"),
    ...Array.from(field.labels || [], label => label.textContent)].join(" ");
  const codeHint = /(?:\botp\b|totp|otp[_-]?code|one[ _-]?time|[2m]fa|(?:verif(?:y|ication)|security|login|auth|pass)[ _-]?code)/i;
  if (!field.autocomplete.split(/\s+/).includes("one-time-code") && !codeHint.test(description)) return false;
  const split = field.maxLength === 1;
  const fields = split ? [...field.parentElement.querySelectorAll(":scope > input")] : [field];
  if (split) {
    if (![4,5,6,8].includes(fields.length) || fields[0] !== field ||
        fields.some(f => f.maxLength !== 1 || f.form !== field.form || !eligible(f))) return false;
  } else if (field.maxLength >= 0 && field.maxLength < 4) return false;
  if (code === null) {
    globalThis.codeTapPending = {nonce, field, fields, url:location.href};
    return true;
  }
  const pending = globalThis.codeTapPending;
  delete globalThis.codeTapPending;
  if (pending?.nonce !== nonce || pending.field !== field || pending.url !== location.href ||
      pending.fields.length !== fields.length || fields.some((f,i) => pending.fields[i] !== f) ||
      typeof code !== "string" || !/^[a-z0-9]{4,10}$/i.test(code) ||
      (split ? code.length !== fields.length : field.maxLength >= 0 && code.length > field.maxLength) ||
      ((split || field.type === "number") && !/^\d+$/.test(code))) return false;
  // Set all values before events can move focus. Never synthesize Return or submit.
  const set = Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value").set;
  fields.forEach((input,i) => set.call(input, split ? code[i] : code));
  for (const input of fields) {
    if (!input.isConnected || location.href !== pending.url) break;
    input.dispatchEvent(new Event("input", {bubbles:true}));
    input.dispatchEvent(new Event("change", {bubbles:true}));
  }
  return true;
}
