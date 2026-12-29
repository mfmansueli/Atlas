//
//  OverviewNumberFacts.swift
//  Atlas
//

import Foundation

/// What the three numbers are made of, over Analytics' last 28 days.
struct OverviewNumberFacts: Hashable, Sendable {
    /// Of the people who saw the app in App Store search, how many opened
    /// its page.
    struct Search: Hashable, Sendable {
        var rate: Double
        /// Before the change, or in the 28 days before; nil when it didn't
        /// really move.
        var before: Double?
        /// "the new screenshots"; nil when it's the period before.
        var change: String?
    }

    var first: Date
    var last: Date
    /// No 28 days before to compare with.
    var isNew = false
    var downloads: Int?
    /// The downloads that came from App Store search.
    var searchDownloads: Int?
    var search: Search?
    var trials: Int?
    var sellsSubscriptions = true
    /// Why a trial count is missing: the vendor number, or the key.
    var canReadSales = true
}
