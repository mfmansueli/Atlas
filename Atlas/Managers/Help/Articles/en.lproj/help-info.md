---
id: info
group: listing
title: App Information, privacy and compliance
summary: The answers Apple asks for once per app: category, age rating, accessibility, App Privacy and App Compliance.
keywords: app information, category, games subcategory, sign-in, demo account, privacy choices, accessibility url, age rating, accessibility, app privacy, privacy labels, nutrition labels, compliance, trader, dsa, icp, china, licence, license, export compliance, encryption, ITSAppUsesNonExemptEncryption, info.plist, apple tv, tvos, privacy policy, files, attachment, demo video, not on sale, january
showMe: section:appInformation
related: suggest
---
Each page shows its status: up to date, suggestions waiting, or needs you.

An assistant can read your project and suggest answers, with the evidence beside each one.

- **Suggested fields**: Games subcategories in General, App Review's sign-in and demo user name, the accessibility URL, and each language's User Privacy Choices URL. The demo password is never read or suggested; you type it.
- **App Privacy's bar** accepts or dismisses suggested User Privacy Choices URLs and jumps between languages with one. App Privacy's answers are never in it: you accept each in the worksheet.
- **Age Rating** names the questions Apple wants answered by a day, also for an app that’s already on the App Store. The preview shows each region’s rating: what your answers add up to, and what Apple shows there now.
- **Apple TV Privacy Policy**: an app with a tvOS version needs the policy’s whole text in each language, under **App Privacy → Privacy URLs**. Apple TV has no browser.
- **Files for the reviewer** in App Review: a demo video or a license. Assistants never see them.
- **App Compliance** covers rules in some countries: trader details in the EU, the ICP filing number in China mainland, and licences. It also says where Apple keeps the app off sale, and why.
- **Export Compliance** asks whether the app uses encryption that needs documents. If App Store Connect has only a build's answer, the page shows exempt encryption, marked as the build's answer: it can't tell exempt from none.
- **Skip the question for every build**: once the answers are settled (answered, confirmed or uncontradicted), **Add It to the Project** asks Claude Code to add `ITSAppUsesNonExemptEncryption` to the app target, as the `INFOPLIST_KEY_` build setting or in Info.plist. Non-exempt encryption also needs an approved declaration's code. Claude Code commits only if your project's instructions say so, and never pushes or uploads. The card shows where the key is, or marks it inferred when your newest uploads arrive already answered.

> These answers are statements you make to Apple and to regulators. Atlas never accepts them for you, including with Accept All Pages.
