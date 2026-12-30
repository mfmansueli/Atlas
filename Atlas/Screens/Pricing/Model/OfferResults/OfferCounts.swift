//
//  OfferCounts.swift
//  Atlas
//

import Foundation

/// One side of an offer or price change, counted: App Analytics' first
/// downloads, the offer's subscription's trials (Sales and Trends), and
/// every subscription's paid starts.
struct OfferCounts: Hashable, Sendable {
    var downloads = 0
    /// Trials begun on the offer's subscription (every subscription when
    /// the change has none).
    var trials = 0
    /// Those subscriptions' trials that became paid…
    var paidFromTrial = 0
    /// …of their trials that ended: paid, or canceled before any paid period.
    var trialsEnded = 0
    /// Every subscription's paid starts without a trial.
    var directPurchases = 0
    /// Every subscription's trials that became paid.
    var allPaidFromTrial = 0
    /// Every subscription's offers that aren't introductory (codes,
    /// promotional, win-back) and became the standard price.
    var allPaidFromOffers = 0
    /// The days Apple's reports cover on this side.
    var days = 0

    /// Every subscription's paid starts, after a trial, after another offer
    /// or without one.
    var paid: Int { allPaidFromTrial + allPaidFromOffers + directPurchases }
}
