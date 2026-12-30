//
//  PriceTestReturn.swift
//  Atlas
//

import Foundation

/// How far a price test's way back is. Apple keeps one scheduled price per
/// country, so the old prices can't go in the push that starts the test:
/// Atlas adds them to Review & Push once the test price has started
/// (`PriceTestReturnOffer`), and they go in a push of their own.
enum PriceTestReturn: Hashable, Codable, Sendable {
    /// The test price hasn't started everywhere yet.
    case waiting
    /// Added to Review & Push on this day, once: a person who discards it
    /// brings it back from the test's card.
    case offered(day: Date)
    /// Pushed: the old prices start on this day (midnight GMT).
    case scheduled(day: Date)
}
