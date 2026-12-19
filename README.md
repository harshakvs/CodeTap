<p align="center"><img src="Chrome/icon.png" width="72" alt=""></p>
<h1 align="center">CodeTap</h1>
<p align="center"><strong>Choose Copy or Autofill when a verification code arrives.</strong></p>
<p align="center"><a href="https://github.com/harshakvs/CodeTap/releases/download/v0.2.0/CodeTap-demo.html">Try the offline demo</a> · <a href="https://github.com/harshakvs/CodeTap/releases/download/v0.2.0/CodeTap-0.2.0-Chrome.zip">Download for Chrome</a> · <a href="Docs/Gmail.md">Set up Gmail</a> · <a href="https://github.com/harshakvs/CodeTap/releases/tag/v0.2.0">Mac helper and checksums</a></p>

![CodeTap offering Copy and Autofill for a fictional Roho login](Docs/preview.png)

**v0.2.0 preview · Chrome 127+ on Mac and Windows · MIT**

Try the [demo](https://github.com/harshakvs/CodeTap/releases/download/v0.2.0/CodeTap-demo.html) by opening the downloaded HTML file in Chrome. Pick a sample source, click **Autofill**, then **Verify sample code**. It uses fictional messages and runs offline. The Copy button writes the sample code to your clipboard.

## Use the extension

1. Extract the Chrome ZIP into a permanent local folder. Open `chrome://extensions` in desktop Chrome, turn on Developer mode, choose **Load unpacked**, and select the folder containing `manifest.json`. Pin CodeTap.
2. Focus a verification field and click CodeTap. Keyboard shortcuts are **⌘⇧Y** on Mac and **Ctrl+Shift+Y** on Windows. Try pasting `Your verification code is 048621` into CodeTap on a test page.
3. Check the exact destination. **Copy** puts the value on your clipboard. **Autofill** puts it into the original field. A site can submit its form automatically after a field changes.
4. Optionally enable **Open automatically on this site**. Grant access to that specific HTTPS host and reload it. On future visits, focusing an input marked `autocomplete="one-time-code"` can open the popup once a minute per page. Turn off the same switch to stop automatic prompts.

Autofill expects an empty, visible text, tel or number input on the main HTTPS page. It also handles simple groups of 4, 5, 6 or 8 sibling one-character inputs when the first box is focused and marked for codes. Use Copy for nested frames, unusual controls and other browsers. Private browsing and nonstandard ports are excluded from direct fill.

## Where codes come from

| Source | Setup and limits |
| --- | --- |
| **Gmail** | [Configure your own Google client](Docs/Gmail.md), grant read-only access and pair an exact sender with an exact login host. While the picker is open on a matching field it checks for up to a minute. Only a fresh, unambiguous numeric code in a matching subject or preview is suggested. This release does not ship a shared Google client. |
| **Messages and Apple Mail** | On a Mac, select an available system suggestion in the code field or use the optional **Mac helper**. Apple decides which messages qualify. CodeTap does not scan Messages or Mail. |
| **Android SMS** | Select **Android SMS** before requesting the text when possible. [Chrome WebOTP](https://developer.chrome.com/docs/identity/cross-device-webotp) requires compatible desktop and Android Chrome sessions signed into the same Google account, a correctly domain-bound SMS, and phone approval. A participating site may already run its own WebOTP flow. This experimental option cannot read arbitrary texts or retrieve old ones. |
| **Authenticator** | Use the Mac helper to generate time-based codes with a setup key stored in Keychain. |
| **Other providers** | Enter a code or paste a short message with a single numeric code and an English code cue. Review the result. |

Gmail and the Mac helper are independent. Neither is required for paste. There is no Windows desktop app or Android app to install. The Windows path uses the Chrome extension. See [security and privacy](SECURITY.md) before connecting a real account.

## Optional Mac helper

<p align="center"><img src="Docs/picker.png" width="320" alt="Mac menu bar panel"> <img src="Docs/chrome.png" width="280" alt="Mac confirmation for a Chrome request"></p>

Requires macOS 14 or later. [Apple's system suggestions on macOS 26](https://developer.apple.com/documentation/bundleresources/information-property-list/nsautofillrequirestextcontenttypeforonetimecodeonmac) depend on detection and timing. For iPhone SMS, set up [Text Message Forwarding](https://support.apple.com/guide/safari/ibrwa4a6c6c6/mac). [Domain-bound SMS](https://developer.apple.com/documentation/security/enabling-autofill-for-domain-bound-sms-codes) may only appear on the matching site.

Extract the Mac ZIP and move CodeTap.app into Applications. The app is ad-hoc signed without Apple notarization. If macOS blocks a download, build locally with Swift 6 and Apple's Command Line Tools in a folder outside iCloud Drive.

```sh
git clone https://github.com/harshakvs/CodeTap.git
cd CodeTap
make build
open .build/CodeTap.app
```

Use **Control + Option + O** or the menu bar icon. Choose **Add account** for a manual Base32 setup key or standard TOTP link. Keep recovery codes safe. A raw key defaults to SHA-1, six digits and 30 seconds. TOTP links support SHA-1, SHA-256 and SHA-512 with six or eight digits and periods of 15–120 seconds. CodeTap prompts for device-owner authentication before using a saved key.

To connect to Chrome, keep CodeTap.app in Applications. Run `bash connect-chrome.sh` from the extracted Mac release folder, or `Scripts/connect-chrome.sh` from a checkout. Click **Mac helper** in the popup to open the native picker. Only accounts configured with the exact login hostname appear there. Choose **Fill** in that window to approve direct insertion.

**Upgrading from CodeSprig.** Quit the old app and install the renamed one. The Keychain service and extension ID are unchanged. Run the new registration script, remove the old `io.github.harshakvs.codesprig.json` registration, and reload the new extension folder. macOS may ask you to approve Keychain access again.

## Contributing

Use Node 20+ for extension tests. On a Mac, `make test` also checks the 18 [RFC 6238](https://www.rfc-editor.org/rfc/rfc6238) vectors. Run `make fields` for headless Chrome, `make integration` for a temporary Keychain fixture and isolated pasteboard, `make demo` for the single-file HTML demo, `make preview` for synthetic Mac screenshots and `make universal` for both Mac architectures. [Related tools and design decisions](Docs/Alternatives.md).

Use made-up examples for issues, screenshots and pull requests. Include the platform, Chrome version and steps to reproduce.

**Remove CodeTap.** Disconnect Gmail in Settings and revoke the grant in [Google Account](https://myaccount.google.com/connections). Remove the extension from Chrome. If you have backups and want to remove saved keys, first delete the accounts inside the Mac helper. Quit and trash the app, then remove only `~/Library/Application Support/Google/Chrome/NativeMessagingHosts/io.github.harshakvs.codetap.json`. Removing the app alone leaves Keychain items intact.
