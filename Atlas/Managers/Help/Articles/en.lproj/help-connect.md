---
id: connect
group: start
title: Connect to App Store Connect
summary: Keep this window next to your browser. It takes about two minutes.
keywords: own key, individual key, my own key, key, api key, p8, issuer, issuer id, key id, team key, admin, app manager, account, connect, sign in, login, integrations
showMe: settings:accounts
link: Open App Store Connect | https://appstoreconnect.apple.com/access/integrations/api
related: privacy, fix
---
1. **Open Users and Access, then Integrations.** Sign in to App Store Connect. Both are at the top of the page.

![Users and Access, then Integrations](help-connect-1)

2. **Create a Team Key with Admin access.** Choose Team Keys and click +. Name it “Atlas”, pick Admin, then Generate.

![Team Keys, + and Admin](help-connect-2)

3. **Download the key file.** Click Download in your key’s row. Keep the file safe: Apple allows one download.

![Download in your key’s row](help-connect-3)

4. **Copy the two IDs into Atlas.** Issuer ID: top of the page. Key ID: your key’s row. Then drop the file on Atlas.

![Where the Issuer ID and Key ID are](help-connect-4)

> **Don’t see Integrations?** Only the Account Holder or an Admin can make team keys. Ask them for one, or use your own key.

## With your own key

Choose **My own key** in Atlas. In App Store Connect, click your name, then **Edit Profile**, and generate an Individual API Key. It needs no Issuer ID.

- It does what your role can do.
- It can’t read sales or subscribers: Apple keeps them for team keys. A page Apple refuses says **Needs a team key**.
- No button in your profile? An Admin has to give you the permission “Generate Individual API Keys”.
