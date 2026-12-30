//
//  SampleSeeds.swift
//  Atlas
//

import Foundation

/// What waits in the Sample App the first time it opens.
@MainActor
enum SampleSeeds {
    /// The suggestions of the design's Overview: Lumen's store texts, its
    /// App Information, and What's New in Italian, the one text 1.4 misses.
    static func fill(_ store: FieldSuggestionStore) {
        SuggestionsSampleData.fill(store)
        store.add(
            appID: SampleApps.AppID.lumen, target: .storePage(SampleReleaseData.missingLocale, .whatsNew),
            value: SampleReleaseData.suggestedWhatsNew, reason: "Translated from English, in the voice of your Italian store page.",
            source: .assistant(client: SampleStage.client)
        )
    }
}
