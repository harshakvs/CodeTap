# Connect Gmail to CodeTap

This preview uses [Chrome Identity](https://developer.chrome.com/docs/extensions/reference/api/identity) and the official Gmail API. No server or app password is involved. The personal testing setup requires your own **public Chrome Extension client ID**. Never paste an OAuth client secret, access token or Google password into CodeTap.

For a quick demonstration without an account, download the [offline sample login](https://github.com/harshakvs/CodeTap/releases/download/v0.2.0/CodeTap-demo.html).

## 1. Create a personal test client

1. Load the unpacked extension from the release or the repository's Chrome folder. At `chrome://extensions`, confirm its ID is `dknbeildjobegmpknjcjdblnjpnljjfb`. Use a dedicated Chrome profile signed in to the Google account you intend to test.
2. Open [Google Cloud Console](https://console.cloud.google.com/) and select or create a project you control. Enable the [Gmail API](https://console.cloud.google.com/apis/library/gmail.googleapis.com) in that project.
3. In [Google Auth Platform](https://console.cloud.google.com/auth/overview), complete the app branding and contact details. For a personal account choose **External**, keep publishing status **Testing**, and add your email under **Audience → Test users**. Managed accounts may need their administrator.
4. Under **Data Access**, add `https://www.googleapis.com/auth/gmail.readonly`. This is a [restricted Google scope](https://developers.google.com/workspace/gmail/api/auth/scopes). It grants mailbox-wide read access. A sender pairing limits CodeTap's behavior, not the permission Google grants.
5. Under **Clients → Create client**, choose **Chrome Extension**. Use the extension ID above as the item ID. Copy the public client ID ending in `.apps.googleusercontent.com`. See [Google's Chrome extension OAuth guide](https://developer.chrome.com/docs/extensions/how-to/integrate/oauth).

## 2. Configure the extension

1. Right-click CodeTap's toolbar icon and choose **Options**. Paste the client ID and select **Download manifest**. The file is generated locally with the Chrome Identity permission, Gmail API host, public ID and read-only scope.
2. Save the downloaded file as `manifest.json` in the unpacked extension folder, replacing its original manifest. Ensure there is no extra suffix such as ` (1)` or `.txt`.
3. Click **Reload** on the CodeTap card at `chrome://extensions`. Reopen Options, choose **Connect Gmail** and complete Google's consent flow for your own test project. Never approve an unfamiliar project. Reopen Options if the connection needs renewal.

## 3. Pair the site with its sender

Look at the exact hostname in the address bar of the genuine login page and the full sender address on an earlier email you know to be authentic. Enter that pair in Options. The demo uses `login.roho.example` and `security@roho.example`. Those are fictional and cannot deliver messages. Save a separate pairing for each login hostname. Avoid pairing an unrelated sender with a site.

Focus the code field and open CodeTap. With a matching pair, the popup checks immediately and then every five seconds for up to a minute. It uses [messages.list](https://developers.google.com/workspace/gmail/api/reference/rest/v1/users.messages/list) for one recent Inbox result and [messages.get](https://developers.google.com/workspace/gmail/api/reference/rest/v1/users.messages/get) for the arrival time, headers and short preview. It ignores messages older than two minutes, wrong senders, missing or mismatched DMARC results and ambiguous codes. No result is stored after the popup closes.

**If nothing appears**, check the account, the exact pair, the sender authentication and whether the numeric code is near the start of the message. CodeTap does not fetch the full body to recover a missing preview. Use manual paste for unsupported formats. Closing the popup stops the check.

## Disconnect or distribute

Choose **Disconnect** to stop Gmail lookups and clear the extension's cached Google tokens. Remove saved pairings independently. [Revoke the Google grant](https://myaccount.google.com/connections) to remove provider-side access. If you replace the extension folder during an upgrade you may need to generate its manifest again.

The personal setup is for your own test use. A broadly distributed Google client requires adherence to the [Google Workspace user data policy](https://developers.google.com/workspace/workspace-api-user-data-developer-policy) and any required [restricted scope review](https://developers.google.com/identity/protocols/oauth2/production-readiness/restricted-scope-verification). No approval or verification by Google is claimed for this preview.
