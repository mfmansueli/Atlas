//
//  FindingSize.swift
//  Atlas
//

import Foundation

/// About how much a month a finding is about: what a step lost at its own
/// earlier rate, what a country misses at the rest of the app's. Worked out
/// from the app's numbers only, and never what a change will bring.
struct FindingSize: Hashable, Sendable, Codable {
    enum Unit: String, Hashable, Sendable, Codable {
        case downloads, trials, paidPlans, subscribers
        /// Proceeds, in US dollars.
        case dollars
    }

    /// The days of a month, as Billing counts what's lost in one.
    static let month = 30.0
    /// Under two a month there's nothing to size.
    static let minimum = 2.0

    /// A month's.
    var amount: Double
    var unit: Unit

    /// `amount` counted over `days`, as a month's; nil when it isn't known
    /// or is too small to say.
    init?(_ amount: Double?, over days: Int, unit: Unit) {
        guard let amount, amount.isFinite, days > 0 else { return nil }
        let monthly = amount * Self.month / Double(days)
        guard monthly >= Self.minimum else { return nil }
        self.amount = monthly
        self.unit = unit
    }

    /// Two figures from 100 on: an estimate of 1,234 reads as 1,200.
    var rounded: Int {
        guard amount >= 100 else { return Int(amount.rounded()) }
        let step = pow(10, log10(amount).rounded(.down) - 1)
        return Int(((amount / step).rounded() * step).rounded())
    }

    /// "about 40 downloads", "about $120".
    var text: String {
        let count = AnalyticsText.count(rounded)
        return switch unit {
        case .downloads: String(localized: "about \(count) downloads", comment: "kind:label · a finding's size, a month")
        case .trials: String(localized: "about \(count) trials", comment: "kind:label · a finding's size, a month")
        case .paidPlans: String(localized: "about \(count) paid plans", comment: "kind:label · a finding's size, a month")
        case .subscribers: String(localized: "about \(count) subscribers", comment: "kind:label · a finding's size, a month")
        case .dollars: String(localized: "about \(AnalyticsText.dollars(Decimal(rounded)))", comment: "kind:label · a finding's size, proceeds a month")
        }
    }

    /// The size as the card's last number.
    var number: FindingNumber {
        FindingNumber(label: String(localized: "At stake, a month", comment: "kind:label · a finding's number: about how much it concerns"), value: text)
    }

    /// The same size in downloads, at the app's own rates in `totals`: only
    /// to order findings of different units, never shown.
    func downloads(at totals: FunnelTotals) -> Double {
        let perDownload: Double? = switch unit {
        case .downloads: 1
        case .trials: totals.fraction(.trials)
        case .paidPlans, .subscribers: Self.each(totals.paid.map(Double.init), of: totals.downloads)
        case .dollars: Self.each(totals.proceeds.map { NSDecimalNumber(decimal: $0).doubleValue }, of: totals.downloads)
        }
        guard let perDownload, perDownload > 0 else { return amount }
        return amount / perDownload
    }

    private static func each(_ value: Double?, of downloads: Int?) -> Double? {
        guard let value, let downloads, downloads > 0 else { return nil }
        return value / Double(downloads)
    }
}
