//
//  PricingPage.swift
//  Atlas
//

import Foundation

/// Pricing's pages: the subscription prices, the retention messages and
/// offers people see when they cancel, and Results, what each offer and
/// price change did to trials and paid starts (board 101).
enum PricingPage: String, CaseIterable, Identifiable, Sendable {
    case prices
    case retention
    case results

    var id: String { rawValue }

    var title: String {
        switch self {
        case .prices: String(localized: "Prices")
        case .retention: String(localized: "Retention")
        case .results: String(localized: "Results", comment: "kind:segment")
        }
    }
}
