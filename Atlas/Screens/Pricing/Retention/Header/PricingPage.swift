//
//  PricingPage.swift
//  Atlas
//

import Foundation

/// Pricing's pages: the subscription prices, the retention messages and
/// offers people see when they cancel, the purchases promoted on the App
/// Store (board 110), and Results, what each offer and
/// price change did to trials and paid starts (board 101).
enum PricingPage: String, CaseIterable, Identifiable, Sendable {
    case prices
    case retention
    case promoted
    case results

    var id: String { rawValue }

    var title: String {
        switch self {
        case .prices: String(localized: "Prices")
        case .retention: String(localized: "Retention")
        case .promoted: String(localized: "Promoted", comment: "kind:segment · Pricing's page of promoted purchases")
        case .results: String(localized: "Results", comment: "kind:segment")
        }
    }
}
