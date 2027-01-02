//
//  ReviewRiskFactsLoader+Version.swift
//  Atlas
//

import Foundation

extension ReviewRiskFactsLoader {
    /// The version the store page opens on (the one being prepared, else
    /// the live one) and its What's New in every language, with what waits
    /// in Review & Push on top (`listing`).
    static func versionFacts(content: StorePageContent, listing: StoreListing) -> ReviewRiskVersionFacts {
        let version = content.version
        var whatsNew: [String: String] = [:]
        var queued: Set<String> = []
        if listing.applies(.whatsNew) {
            for locale in listing.displayLocales {
                let draft = listing.draft(.whatsNew, in: locale)
                whatsNew[locale.code] = draft.local
                if draft.isPending { queued.insert(locale.code) }
            }
        }
        return ReviewRiskVersionFacts(
            versionID: version.id,
            versionString: version.versionString,
            state: version.state.rawValue,
            isFirstVersion: version.listingVersion.isFirstVersion,
            isEditable: version.isEditable,
            primaryLocale: content.primaryLocale.code,
            whatsNew: whatsNew,
            queuedWhatsNew: queued
        )
    }
}
