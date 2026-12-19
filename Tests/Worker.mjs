import fs from "node:fs";
import vm from "node:vm";
import { createHash } from "node:crypto";
import assert from "node:assert/strict";
import { test } from "node:test";

const read = path => fs.readFileSync(new URL("../" + path, import.meta.url), "utf8");
test("ID, allowed origin and permissions match the native host", () => {
  const manifest = JSON.parse(read("Chrome/manifest.json"));
  const id = createHash("sha256").update(Buffer.from(manifest.key, "base64")).digest("hex")
    .slice(0, 32).replace(/./g, n => String.fromCharCode(97 + parseInt(n, 16)));
  for (const path of ["Sources/Browser.swift", "Scripts/connect-chrome.sh"]) {
    assert(read(path).includes("chrome-extension://" + id + "/"));
  }
  assert.deepEqual(manifest.permissions, ["activeTab", "scripting", "nativeMessaging"]);
  assert(!manifest.host_permissions && !manifest.content_scripts);
});

async function run(options = {}) {
  const tab = { id: 1, windowId: 2, url: options.url ?? "https://login.example.com/verify", active: true };
  const scripts = [], messages = [];
  let clicked;
  const chrome = {
    action: {
      onClicked: { addListener(f) { clicked = f; } },
      setTitle() {}, setBadgeText() {}, setBadgeBackgroundColor() {}
    },
    scripting: { async executeScript(input) {
      scripts.push(input);
      return [{ result: options.valid ?? true, documentId: "first" }];
    } },
    tabs: { get: async () => ({ ...tab, ...options.next }) },
    runtime: { async sendNativeMessage(name, message) {
      assert.equal(name, "io.github.harshakvs.codesprig");
      messages.push({ ...message });
      return options.cancel ? {} : { code: "012345" };
    } }
  };
  vm.runInNewContext(read("Chrome/worker.js"), {
    chrome, URL, importScripts() {}, useField() {}, crypto: { randomUUID: () => "test-id" }
  });
  await clicked(tab);
  return { scripts, messages };
}

test("only hostname leaves browser and only the first document receives the reply", async () => {
  const { scripts, messages } = await run();
  assert.deepEqual(messages, [{ host: "login.example.com" }]);
  assert.equal(scripts.length, 2);
  assert.equal(scripts[1].target.documentIds[0], "first");
  assert.equal(scripts[1].args[2], "012345");
});
test("abort before sending a code on tab change, navigation, dismissal or invalid field", async () => {
  for (const options of [{ next: { active: false } }, { next: { windowId: 7 } },
      { next: { url: "https://login.example.com/other" } }, { cancel: true }, { valid: false }]) {
    const {scripts, messages} = await run(options);
    assert.equal(scripts.length, 1);
    if (options.valid === false) assert.equal(messages.length, 0);
  }
});
test("no request from nonstandard origins", async () => {
  for (const url of ["http://example.org", "chrome://settings", "https://user@example.org",
                     "file:///demo", "https://example.org:8443"]) {
    const {scripts, messages} = await run({ url });
    assert.equal(scripts.length + messages.length, 0);
  }
});
