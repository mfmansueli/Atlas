//
//  SampleLedger+StorePage.swift
//  Atlas
//

import Foundation

/// The Store Page's texts pushed in the sample, laid over Lumen's.
extension SampleLedger {
    /// `content` with every text and language pushed for its version and
    /// for the app itself.
    func applying(to content: StorePageContent, appID: StoreApp.ID) -> StorePageContent {
        var content = content
        let prefixes = ["storePage.\(appID).appInfo.\(content.ids.appInfoID).", "storePage.\(appID).version.\(content.ids.versionID)."]
        for prefix in prefixes {
            for change in pushed(prefix) {
                guard let code = change.id.dropFirst(prefix.count).split(separator: ".").first,
                      let locale = StoreLocaleCatalog.locale(code: String(code)) else { continue }
                if !content.locales.contains(locale) { content.locales.append(locale) }
                for (field, value) in Self.texts(of: change) {
                    content.texts[locale, default: [:]][field] = value.isEmpty ? nil : value
                }
            }
        }
        return content
    }

    /// The fields a change's requests write.
    private static func texts(of change: PendingChange) -> [ListingField: String] {
        var texts: [ListingField: String] = [:]
        for body in change.requests.compactMap(\.body) {
            guard let document = try? JSONDecoder().decode(StorePageWriteDocument.self, from: body) else { continue }
            for (name, value) in document.data.attributes {
                guard let field = ListingField(rawValue: name) else { continue }
                texts[field] = value ?? ""
            }
        }
        return texts
    }
}
