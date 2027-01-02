---
id: privacy
group: atlas
title: Your key and your data
summary: Your App Store Connect key never leaves this Mac. Here’s what does.
keywords: privacy, data, key, keychain, p8, security, tracking, analytics, crash, remove, delete, export, activity
showMe: settings:privacy
link: Read the Privacy Policy | https://appoliumlabs.web.app/atlas/privacy
related: connect, assistant
---
- The key is in the Keychain. Requests are signed here and go straight to Apple.
- The App Store gets your apps’ IDs, for their public ratings, and each word you check with its country. Images and videos load from Apple’s servers.
- Apple Ads, if you connect it, gets words, a country and your account’s number, to read the popularity score. For Ideas from Apple, it also gets your app’s Apple ID and a category. Its key is in the Keychain too, and its scores and ideas never go to an assistant.
- Atlas asks open.er-api.com for exchange rates, and opens your store page’s links to see that they work.
- An assistant gets what it asks for through a server on this Mac: texts, captures, prices, reports, customer reviews. It gets your App Review contact only when it asks for it. Never a key.
- What an assistant reads goes to the company behind it or its AI model, under that company’s own privacy policy.
- With an API key, the texts behind each suggestion go to the provider you chose, with the reviews, commits and changelog you allow.
- Apple’s model and translation run on this Mac.
- Atlas’s developer receives nothing: Atlas has no analytics or crash reporting of its own.

## Activity

Activity lists every push from this Mac. Assistants’ calls are kept only while Atlas is open: the last 200.

## Remove everything

**Remove All Keys and Data…** in Settings → Privacy & Data deletes every key, password, draft and setting, and takes Atlas out of your assistants’ settings where it can. macOS doesn’t let Atlas delete its Claude Code helper: the confirmation shows where it is.
