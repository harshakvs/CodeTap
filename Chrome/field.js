// Runs in Chrome's isolated world. Pass 1 remembers the actual input element.
// Pass 2 requires the same document, URL, element and focus after approval.
function useField(origin, nonce, code) {
  if (self !== top || location.origin !== origin || document.visibilityState !== "visible") return false;
  const field = document.activeElement;
  if (!(field instanceof HTMLInputElement) || field.disabled || field.readOnly || field.value ||
      !["text", "tel", "number"].includes(field.type)) return false;
  const box = field.getBoundingClientRect();
  const style = getComputedStyle(field);
  if (box.width < 16 || box.height < 12 || style.visibility !== "visible" || Number(style.opacity) === 0 ||
      document.elementFromPoint(box.x + box.width / 2, box.y + box.height / 2) !== field) return false;
  const description = [field.name, field.id, field.placeholder, field.getAttribute("aria-label"),
    ...Array.from(field.labels || [], label => label.textContent)].join(" ");
  const codeHint = /(?:\botp\b|totp|otp[_-]?code|one[ _-]?time|[2m]fa|(?:verif(?:y|ication)|security|login|auth|pass)[ _-]?code)/i;
  if (!field.autocomplete.split(/\s+/).includes("one-time-code") && !codeHint.test(description)) return false;
  if (field.maxLength >= 0 && field.maxLength < 4) return false;
  if (code === null) {
    globalThis.codeSprigPending = { nonce, field, url: location.href };
    return true;
  }
  const pending = globalThis.codeSprigPending;
  delete globalThis.codeSprigPending;
  if (pending?.nonce !== nonce || pending.field !== field || pending.url !== location.href ||
      !/^[a-z0-9]{4,10}$/i.test(code) || (field.maxLength >= 0 && code.length > field.maxLength) ||
      (field.type === "number" && !/^\d+$/.test(code))) return false;
  // Use the standard setter for controlled inputs. Never synthesize Return or submit.
  Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, "value").set.call(field, code);
  field.dispatchEvent(new Event("input", { bubbles: true }));
  field.dispatchEvent(new Event("change", { bubbles: true }));
  return true;
}
