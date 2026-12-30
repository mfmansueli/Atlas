//
//  ChangeKind.swift
//  Atlas
//

import Foundation

/// What a push from Atlas changed, which decides the step it's
/// measured on.
enum ChangeKind: String, Hashable, Sendable, Codable {
    /// Name, subtitle or keywords: what search shows and matches.
    case searchText
    /// Description, promotional text, What's New: read on the page.
    case pageText
    case screenshots
    /// Prices have their own results in Pricing → Results.
    case prices
    /// The paywall's text.
    case inAppTexts

    var area: AnalyticsArea {
        switch self {
        case .searchText, .pageText: .storePage
        case .screenshots: .screenshots
        case .prices: .pricing
        case .inAppTexts: .inAppTexts
        }
    }

    /// The number the change should move; nil for prices. For search text
    /// it's how often search shows the app: the words decide who finds it,
    /// and nobody sees the keywords. The share who open the page can fall
    /// while more people find it, so it's a second line.
    var stage: FunnelStage? {
        switch self {
        case .searchText: .impressions
        case .screenshots: .pageViews
        case .pageText: .downloads
        case .inAppTexts: .trials
        case .prices: nil
        }
    }

    /// Search text and screenshots are measured on search only: it's where
    /// the words match, and where people see the screenshots before they
    /// open the page.
    var source: String? {
        switch self {
        case .searchText, .screenshots: "App Store Search"
        case .pageText, .prices, .inAppTexts: nil
        }
    }

    /// The other steps, checked so a change that helped one didn't hurt them.
    var otherStages: [FunnelStage] {
        switch self {
        case .searchText: [.pageViews, .downloads, .trials]
        case .screenshots: [.downloads, .trials]
        case .pageText: [.trials]
        case .inAppTexts: [.paid]
        case .prices: []
        }
    }
}
