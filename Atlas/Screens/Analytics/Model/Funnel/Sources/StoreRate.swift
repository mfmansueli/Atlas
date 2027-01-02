//
//  StoreRate.swift
//  Atlas
//

import Foundation

/// A rate of the store page, which Apple's rows give by source and country
/// together, and what one row adds to each of its two counts. The same
/// counts as `FunnelTotals.rateCount`.
enum StoreRate: String, Hashable, Sendable, CaseIterable {
    case pageViews
    case downloads
    case downloadsPerImpression

    init?(_ stage: FunnelStage) {
        switch stage {
        case .pageViews: self = .pageViews
        case .downloads: self = .downloads
        case .impressions, .trials, .paid: return nil
        }
    }

    func count(_ fact: EngagementFact) -> Int {
        switch self {
        case .pageViews: fact.seenPageViews
        case .downloads: fact.pageDownloads
        case .downloadsPerImpression: fact.isSeenFirst ? fact.downloads : 0
        }
    }

    func total(_ fact: EngagementFact) -> Int {
        switch self {
        case .pageViews, .downloadsPerImpression: fact.impressions
        case .downloads: fact.pageViews
        }
    }

    var title: String {
        switch self {
        case .pageViews: FunnelStage.pageViews.rateTitle
        case .downloads: FunnelStage.downloads.rateTitle
        case .downloadsPerImpression: String(localized: "Downloads per impression", comment: "kind:label · a finding's number")
        }
    }
}
