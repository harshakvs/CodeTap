// Registered only for a single HTTPS host chosen by the user. No message or
// input value is read here. The actual check happens when the popup opens.
(() => {
  let last = 0;
  function notify(field) {
    if (document.hidden || document.activeElement !== field || !(field instanceof HTMLInputElement) ||
        !field.autocomplete.split(/\s+/).includes("one-time-code") || Date.now() - last < 60000) return;
    last = Date.now();
    chrome.runtime.sendMessage({kind: "suggest"}).catch(() => {});
  }
  document.addEventListener("focusin", event => notify(event.target), true);
  notify(document.activeElement);
})();
