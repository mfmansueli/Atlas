//
//  SampleRetentionServices.swift
//  Atlas
//

import Foundation

/// Retention's sample data for Lumen Journal (no messages for the other
/// apps), the Asset Library's four images, and the canned translator.
struct SampleRetentionServices: RetentionServices {
    #if DEBUG
    /// The state a scene opens in.
    var launch: RetentionDebugLaunch?
    #endif
    var translator: any ListingTranslator = SampleListingTranslator()
    /// What was pushed in the Sample App, laid over the messages.
    var ledger: SampleLedger?

    func content(for app: StoreApp, subscriptions: [RetentionSubscription]) async throws -> RetentionContent {
        guard app.id == SampleApps.AppID.lumen else {
            return RetentionContent(subscriptions: subscriptions, messages: [], offers: [], languages: RetentionLanguages.standard, sourceLocale: .englishUS)
        }
        let content = RetentionContent(
            subscriptions: subscriptions,
            messages: messages,
            offers: RetentionSampleData.offers,
            languages: RetentionLanguages.standard,
            sourceLocale: .englishUS
        )
        return ledger?.applying(to: content, appID: app.id) ?? content
    }

    /// The live message, or the ones a scene opens with.
    private var messages: [RetentionMessage] {
        #if DEBUG
        if let messages = launch?.remoteMessages { return messages }
        #endif
        return [RetentionSampleData.liveMessage]
    }

    func libraryImages(for app: StoreApp) async throws -> [RetentionImage] {
        app.id == SampleApps.AppID.lumen ? RetentionSampleData.images : []
    }
}
