//
//  OfferResultsOutcome.swift
//  Atlas
//

import Foundation

/// What Pricing → Results can say about trials and offers (board 101), for
/// the page and for `get_offer_results`: the report, or why there isn't one.
enum OfferResultsOutcome: Hashable, Sendable {
    /// No offer or price change pushed or queued, and no trial yet.
    case empty
    /// Sales and Trends or App Analytics aren't set up or haven't arrived.
    case needsData
    /// The key's role can't read sales (403): the changes, unread.
    case cantReadSales(OfferResultsReport, AppleErrorCopy)
    case ready(OfferResultsReport)

    static func make(changes: [OfferResultChange], input: PricingSalesInput?, today: Date) -> OfferResultsOutcome {
        guard let input else { return changes.isEmpty ? .empty : .needsData }
        if input.salesState == .keyCannotRead {
            return .cantReadSales(OfferResultsEvaluator.unread(changes: changes), cantReadSalesCopy)
        }
        let reader = OfferCountsReader(input: input)
        guard reader.canReadSales, reader.hasDownloads else { return changes.isEmpty ? .empty : .needsData }
        let report = OfferResultsEvaluator.report(changes: changes, reader: reader, today: today)
        return report.isEmpty ? .empty : .ready(report)
    }

    /// The banner's bold first sentence.
    static var cantReadSalesTitle: String {
        String(localized: "This key can’t read sales.", comment: "kind:error · Pricing → Results")
    }

    /// What to do.
    static var cantReadSalesMessage: String {
        String(localized: "Use a key with Admin, Finance or Sales access.", comment: "kind:error · Pricing → Results")
    }

    /// AppleErrorCopy for a 403 on Sales and Trends.
    static var cantReadSalesCopy: AppleErrorCopy {
        AppleErrorCopy(
            summary: "\(cantReadSalesTitle) \(cantReadSalesMessage)",
            details: String(localized: "App Store Connect answered 403 for Sales and Trends.", comment: "kind:error · details"),
            fixTopic: .cantReadSales
        )
    }

    var report: OfferResultsReport? {
        switch self {
        case let .ready(report), let .cantReadSales(report, _): report
        case .empty, .needsData: nil
        }
    }
}
