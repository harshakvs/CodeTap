<p align="center"><img src="Chrome/icon.png" width="80" alt=""></p>
<h1 align="center">CodeSprig</h1>
<p align="center"><strong>One Mac shortcut for codes from Messages, Mail and your authenticator.</strong></p>

Press **⌃⌥O** (Control + Option + O), choose a code and paste it with **⌘V**. The optional Chrome extension can fill a supported field directly with your approval. CodeSprig has no server, analytics, inbox access or third-party runtime dependencies.

<p align="center">
  <img width="347" src="Docs/picker.png" alt="Menu-bar picker with the Messages and Mail field and two example authenticators">
  <img width="302" src="Docs/chrome.png" alt="Chrome approval window showing the exact destination and a sample code">
</p>

## Get started

**macOS 14 or later · Apple silicon and Intel · MIT · v0.1.0 preview**

Build locally with Apple's Command Line Tools and Swift 6. If needed, run `xcode-select --install` first. Use a local folder outside iCloud Drive.

```sh
git clone https://github.com/harshakvs/CodeSprig.git
cd CodeSprig
make build
open .build/CodeSprig.app
```

To keep it, quit CodeSprig and move `.build/CodeSprig.app` to Applications. A [universal preview ZIP](https://github.com/harshakvs/CodeSprig/releases/tag/v0.1.0) is also available. It's ad-hoc signed and has no Apple notarization. macOS may block a downloaded build. Use the source build above if that happens.

**Try it without a real account.** Open the leaf in the menu bar, paste `Your example code is 084621`, choose **Copy**, then paste into a blank note. The leading zero should survive. Copying replaces your current clipboard contents.

## Choose a source

| Source | How to use it |
| --- | --- |
| SMS or iMessage | Set up [Text Message Forwarding](https://support.apple.com/guide/safari/ibrwa4a6c6c6/mac) if needed. Focus the Messages & Mail field and select a macOS suggestion. |
| Email | Set up the account in Apple Mail. Choose the macOS suggestion, or paste a code from any email client. |
| Authenticator | Choose **Add account**. Enter a name and the site's manual setup key or a standard `otpauth://totp/` link. Keep recovery codes somewhere safe. Click an account to authenticate with your Mac and generate its current code. |

On [macOS 26 and later](https://developer.apple.com/documentation/bundleresources/information-property-list/nsautofillrequirestextcontenttypeforonetimecodeonmac), Apple can offer codes detected in Messages or Mail within the last three minutes. Suggestions depend on your system, timing and message. [Domain-bound SMS codes](https://developer.apple.com/documentation/security/enabling-autofill-for-domain-bound-sms-codes) may only appear on the matching site. Use the site's native AutoFill when offered. You can always enter a code yourself.

- The field accepts 4–10 ASCII letters and digits with at least one digit. It can also pick one numeric code out of a message with an English code cue. Review the result before using it.
- The authenticator supports [RFC 6238](https://www.rfc-editor.org/rfc/rfc6238) SHA-1, SHA-256 and SHA-512 with 6 or 8 digits and periods of 15–120 seconds. A raw Base32 key defaults to SHA-1, 6 digits and 30 seconds. QR images and HOTP are unsupported.
- If the shortcut is taken, click the menu-bar leaf. Escape closes the picker. Copying a code returns you to the previous app. The clipboard is cleared after at most 30 seconds while running, or sooner when a TOTP expires, provided nothing else was copied.

## Optional direct fill in Google Chrome

1. Put the app in Applications. Run `Scripts/connect-chrome.sh` from this checkout. With the release ZIP, run `bash connect-chrome.sh` from the extracted folder. This registers a user-level [native messaging host](https://developer.chrome.com/docs/extensions/develop/concepts/native-messaging).
2. Keep the **Chrome** folder in a stable location. Go to `chrome://extensions`, enable Developer mode, choose **Load unpacked** and select that folder. Pin the leaf.
3. For saved authenticators, set the exact login hostname when adding the account, for example `login.example.com`. Leaving it blank makes the account copy-only. A different subdomain won't match.
4. Focus an empty single code field. Click the extension or press **⌘⇧Y**. Check the full hostname against Chrome's address bar, then choose **Fill**. An exclamation badge means the operation stopped. Hover over the icon for details.

The extension uses [activeTab](https://developer.chrome.com/docs/extensions/develop/concepts/activeTab) after your click. It supports ordinary HTTPS sites on the default port and a visible text, telephone or number input marked as a one-time code or labeled accordingly. It checks the original document, URL and field again before filling. For split boxes, iframes, other browsers and unusual forms, use the menu bar. A site can submit as soon as its field changes.

## Trust and development

This is an early release. Review the [security model](SECURITY.md) before using a real setup key. See [existing tools and design choices](Docs/Alternatives.md) for the comparison that shaped this project.

| Command | What it checks or creates |
| --- | --- |
| `make test` | Swift code checks, including 18 RFC vectors, and extension worker tests using Node 20+ |
| `make integration` | Isolated pasteboard, native message protocol, and one temporary Keychain fixture removed at the end |
| `make fields` | Local HTML fixtures in a temporary headless Google Chrome profile |
| `make preview` | Offscreen SwiftUI screens in `.build` using synthetic data |
| `make universal` | An ad-hoc signed Intel and Apple silicon app |

Issues and pull requests are welcome. Include synthetic examples, your macOS and browser versions, and the steps to reproduce. Leave out real messages, setup keys, codes and account details.

**Uninstall.** If you have a backup and want to remove stored keys, delete the accounts in CodeSprig first. Quit the app and move it to Trash. Remove the optional extension at `chrome://extensions` and delete only `~/Library/Application Support/Google/Chrome/NativeMessagingHosts/io.github.harshakvs.codesprig.json`. Removing the app alone leaves Keychain items intact.
