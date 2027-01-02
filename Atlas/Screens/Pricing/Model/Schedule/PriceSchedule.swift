//
//  PriceSchedule.swift
//  Atlas
//

import Foundation

/// When one subscription's queued price changes take effect, and whether
/// existing subscribers keep what they pay today. It applies to every price
/// change of that subscription in the push, and it's written into each
/// change's `POST /v1/subscriptionPrices` (`startDate`,
/// `preserveCurrentPrice`), so the queue is its source of truth.
struct PriceSchedule: Hashable, Sendable {
    /// The start day as App Store Connect takes it ("2026-11-02"); nil
    /// means as soon as Apple allows: at once before the subscription is
    /// approved, then from the next day on (`PriceStartDays`).
    var startDay: String?
    /// Existing subscribers keep their price; only new ones get increases.
    var preservesCurrentPrice = true

    /// As soon as Apple allows, existing subscribers keeping their price:
    /// what every change starts with.
    static let immediate = PriceSchedule()

    var isScheduled: Bool { startDay != nil }

    /// The start day as a date (midnight GMT), or nil when immediate.
    var startDate: Date? {
        startDay.flatMap { try? PriceIndexEdition.parseDay($0) }
    }

    /// "Prices change on Nov 2, 2026 · existing subscribers keep their price".
    var note: String { note(for: []) }

    /// The review group's line for these changes. Keeping a price is only
    /// for increases: everyone subscribed gets a lower price, whatever the
    /// schedule says.
    func note(for changes: [PendingChange]) -> String {
        guard preservesCurrentPrice else { return startNote }
        let moves = changes.compactMap(\.deltaPercent)
        let goesUp = moves.contains { $0 > 0 }
        let goesDown = moves.contains { $0 < 0 }
        let who = switch (goesUp, goesDown) {
        case (_, false): String(localized: "existing subscribers keep their price")
        case (true, true): String(localized: "existing subscribers keep their price where it goes up", comment: "kind:hint")
        case (false, true): String(localized: "existing subscribers pay the lower price too", comment: "kind:hint")
        }
        return startNote + " · " + who
    }

    /// "Prices change on Nov 2, 2026".
    var startNote: String {
        startDate.map { String(localized: "Prices change on \(PricingText.date($0))") }
            ?? String(localized: "Prices change as soon as Apple allows, usually the next day", comment: "kind:hint")
    }

    /// The line over a price group in Review & Push, from every change in
    /// it; nil when none sets a price.
    static func groupNote(for changes: [PendingChange]) -> String? {
        let priced = changes.filter(\.isPriceChange)
        return priced.lazy.compactMap(PriceSchedule.init(change:)).first?.note(for: priced)
    }

    /// "2026-11-02" for a day picked in `calendar` (the Mac's own, since
    /// that's the day the person sees).
    static func day(of date: Date, in calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    /// The date `day` falls on in `calendar`, for the date picker.
    static func date(ofDay day: String, in calendar: Calendar = .current) -> Date? {
        let parts = day.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2]))
    }
}
