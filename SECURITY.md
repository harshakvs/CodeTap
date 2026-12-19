# Security model

Use CodeTap on a trusted Mac with a locked user account. This preview has not had an independent security audit. Keep backup sign-in methods. One-time codes can be phished.

## Extension and optional Gmail access

The default build has no Google OAuth client. It can fill the active tab on request. Automatic popup behavior is optional and requests access only to the selected HTTPS site. The optional HTTPS wildcard in the manifest lets users choose their own hosts. The extension registers a focus listener only for individual sites they enable. This listener sends a prompt request and never receives a code. Chrome site permissions are broader than this use. Disable automatic opening or remove site access to revoke them.

With your Google client configured and authorized, the [read-only Gmail grant](https://developers.google.com/workspace/gmail/api/auth/scopes) permits reading the mailbox. The popup limits its queries to the most recent matching Inbox email from a sender you paired to the login hostname, within two minutes. It requests headers, timestamp and snippet, skips ambiguous numeric candidates, and checks the first Authentication-Results entry for a Google DMARC pass matching the sender domain. This is a heuristic. It cannot prove a code belongs to this login attempt. Check the sender and site before approval.

The extension stores sender mappings, auto-open preferences and a connection flag locally. Google tokens are handled by Chrome Identity. CodeTap does not save tokens or code history in extension storage. Google receives the search request. The extension contacts only the Gmail API for mail, directly from Chrome. There is no CodeTap backend. [Disconnect and revoke instructions](Docs/Gmail.md).

**Browser clipboard.** Copy replaces the system clipboard. Clipboard history, sync and other software may retain it. The extension does not read or automatically clear your clipboard. Autofill avoids copying. Android SMS uses a site-scoped WebOTP request with a 45-second timeout and phone approval. The popup never reads the phone inbox.

## Optional Mac helper

- **Incoming codes.** An AppKit-compatible one-time-code field accepts an Apple suggestion or text you enter. The app never requests Full Disk Access, Accessibility, notification access or access to your mailbox. It keeps no code history. Closing the picker discards its input state. Swift and macOS may retain transient copies in memory.
- **Authenticator keys.** Each seed and configuration is a generic-password item in the [macOS file-based Keychain](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains), with synchronization disabled. Labels, periods and hostnames are visible in item metadata. Listing requests only attributes. The app requests device-owner authentication before reading or deleting a saved seed. That prompt is enforced in app code, separate from the Keychain's access controls. A rebuilt ad-hoc binary may trigger a new Keychain prompt. Verify the build before granting access.
- **Mac helper clipboard.** Copy uses the current-host-only option and concealed/transient hints. Other apps or clipboard managers may read or retain the result. A change counter protects newer clipboard contents. Expiry is best effort and can be delayed by a crash, blocked app or sleep. Copying a setup key into the app does not clear the original source or clipboard history.
- **Mac process.** The native app has no network client, background inbox monitor, listening port or telemetry.

## Chrome and native messaging boundary

Cancel unexpected prompts, including those on sites where you enabled automatic opening. Compare the displayed hostname with the address bar and the service that sent the code. This is especially important for delivered codes because the app cannot verify which site issued them.

Choosing Mac helper asks Chrome to start a one-shot helper over local standard input and output. The helper checks the caller origin and the parent Chrome code-signing identity. The request contains only a hostname and is size-limited. The response contains the chosen code or an empty object. No setup key, account list or message body goes to the extension. CodeTap rechecks the tab and targets the same document and field. The destination website and its scripts can read a filled value immediately, just as if you typed it.

An unpacked extension ID [does not attest to the extension's contents](https://chromium.googlesource.com/chromium/src/+/HEAD/extensions/docs/security_faq.md). Install only reviewed local code. The app relies on the genuine extension to report the right destination. It cannot protect an already compromised Mac, a modified extension, a malicious destination page or a user approving a phishing prompt.

## Reporting

Use [private vulnerability reporting](https://github.com/harshakvs/CodeTap/security/advisories/new) if available. Otherwise open a public issue asking for a private contact without disclosing sensitive details. Use synthetic data only. Never submit a real setup key, message, OTP, login URL or Keychain export.
