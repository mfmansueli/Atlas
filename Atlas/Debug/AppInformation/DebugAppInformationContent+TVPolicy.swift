//
//  DebugAppInformationContent+TVPolicy.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Lumen Journal as an app with a tvOS version: four languages, the Apple
/// TV Privacy Policy written in English and German.
extension DebugAppInformationContent {
    static let tvPolicies: [StoreLocale: String] = [
        .englishUS: """
        Lumen Journal keeps your entries on your devices and in your iCloud account. We can’t read them.

        We count how often the app opens and which screens fail, without your name or your Apple Account. We don’t sell data and we \
        don’t show ads.

        To ask about your data, write to privacy@lumen.example.
        """,
        .german: "Lumen Journal speichert deine Einträge auf deinen Geräten und in deinem iCloud-Account. Wir können sie nicht lesen.",
    ]

    static func withTVPolicies(_ urls: PrivacyURLsContent) -> PrivacyURLsContent {
        var urls = urls
        urls.hasTVOS = true
        urls.locales = urls.locales.filter { [.englishUS, .german, .french, .japanese].contains($0.locale) }.map { remote in
            var remote = remote
            remote.tvPolicyText = tvPolicies[remote.locale] ?? ""
            return remote
        }
        return urls
    }
}
#endif
