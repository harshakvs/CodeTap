# Security model

Use CodeSprig on a trusted Mac with a locked user account. This preview has not had an independent security audit. Keep backup sign-in methods. One-time codes can be phished.

## What stays on the Mac

- **Incoming codes.** An AppKit-compatible one-time-code field accepts an Apple suggestion or text you enter. The app never requests Full Disk Access, Accessibility, notification access or access to your mailbox. It keeps no code history. Closing the picker discards its input state. Swift and macOS may retain transient copies in memory.
- **Authenticator keys.** Each seed and configuration is a generic-password item in the [macOS file-based Keychain](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains), with synchronization disabled. Labels, periods and hostnames are visible in item metadata. Listing requests only attributes. The app requests device-owner authentication before reading or deleting a saved seed. That prompt is enforced in app code, separate from the Keychain's access controls. A rebuilt ad-hoc binary may trigger a new Keychain prompt. Verify the build before granting access.
- **Clipboard.** Copy uses the current-host-only option and concealed/transient hints. Other apps or clipboard managers may read or retain the result. A change counter protects newer clipboard contents. Expiry is best effort and can be delayed by a crash, blocked app or sleep. Copying a setup key into the app does not clear the original source or clipboard history.
- **No backend.** CodeSprig has no telemetry, network client, background inbox monitor or listening port.

## Chrome boundary

Only invoke the extension yourself. Cancel unexpected prompts. Compare the displayed hostname with the address bar and the service that sent the code. This is especially important for delivered codes because the app cannot verify which site issued them.

Chrome starts a one-shot helper over local standard input and output. The helper checks the caller origin and the parent Chrome code-signing identity. The request contains only a hostname and is size-limited. The response contains the chosen code or an empty object. No setup key, account list or message body goes to the extension. The worker rechecks the tab and targets the same document and field. The destination website and its scripts can read a filled value immediately, just as if you typed it.

An unpacked extension ID [does not attest to the extension's contents](https://chromium.googlesource.com/chromium/src/+/HEAD/extensions/docs/security_faq.md). Install only reviewed local code. The app relies on the genuine extension to report the right destination. It cannot protect an already compromised Mac, a modified extension, a malicious destination page or a user approving a phishing prompt.

## Reporting

Use [private vulnerability reporting](https://github.com/harshakvs/CodeSprig/security/advisories/new) if available. Otherwise open a public issue asking for a private contact without disclosing sensitive details. Use synthetic data only. Never submit a real setup key, message, OTP, login URL or Keychain export.
