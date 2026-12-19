# Where CodeTap fits

The core idea already exists. The question is which access a user wants to grant for faster sign-in. This comparison uses the linked product documentation and repositories. It is not an independent security review of those tools.

| Tool | Existing approach | When it makes sense |
| --- | --- | --- |
| [Apple AutoFill](https://support.apple.com/guide/safari/ibrwa4a6c6c6/mac) and [Passwords](https://support.apple.com/guide/passwords/mchl873a6e72/mac) | System suggestions and saved verification codes | Try these first if they already cover your sign-in flow. |
| [2FHey](https://2fhey.com/) | Detects incoming message codes and copies them to the clipboard | You want automatic copy across browsers and apps. |
| [Pillar Box](https://github.com/0xdeafcafe/pillar-box) | Mac companion and Chromium extension for forwarded SMS, using Full Disk Access | You want automatic SMS filling in Chromium browsers. |
| [Keyden](https://github.com/tasselx/Keyden) | Keychain-backed TOTP with QR import and menu-bar copy | You mainly use authenticator accounts and want QR scanning. |
| [CodeCatch](https://github.com/ugzv/CodeCatch) | Detects messages and email, supports multiple mail providers and optional agent integrations | You want broad automatic inbox coverage and are comfortable configuring those connections. |

## What CodeTap prioritizes

The first release put a native Mac picker at the center. Version 0.2 starts in Chrome on Mac or Windows. The user can copy or fill a code while staying on the login page. An optional per-host setting lets the extension offer that choice when the user focuses an explicitly marked verification field.

[Chrome Identity](https://developer.chrome.com/docs/extensions/reference/api/identity) enables an optional Gmail connection without a CodeTap backend. Google grants broad mailbox read access even when a query is narrowly filtered. That trade-off is explicit in the setup flow. The basic extension ships without a Google client or Gmail grant.

The Mac helper defers message detection to Apple. Android SMS uses [WebOTP](https://developer.chrome.com/docs/identity/cross-device-webotp) with phone approval. Neither path provides universal message access. Manual entry covers unsupported sites and providers.
