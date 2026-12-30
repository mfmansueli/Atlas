//
//  SampleStage.swift
//  Atlas
//

import Foundation
import Synchronization

/// Whether the Sample App plays, and on which day. The made-up data is
/// written for November 2026; while the sample is open its dates move with
/// today (README-DS §29), and what an assistant would have written says it
/// came with the sample. DEBUG scenes and tests leave the stage empty, so
/// they keep the dates and names the boards show.
enum SampleStage {
    /// Where the day is kept. The app has one; a test that opens the sample
    /// has its own, so the tests beside it keep the boards' dates.
    final class Place: Sendable {
        fileprivate let today = Mutex<Date?>(nil)
    }

    @TaskLocal static var place = Place()

    /// The day the open sample plays on; nil while it's closed.
    static var today: Date? { place.today.withLock { $0 } }

    static var isOpen: Bool { today != nil }

    /// The sample opens on `day`: from now on its dates count from there.
    static func open(on day: Date = .now) {
        place.today.withLock { $0 = day }
    }

    static func close() {
        place.today.withLock { $0 = nil }
    }

    // MARK: - Dates

    /// The day most of the sample's data was written on: Nov 16, 2026.
    static let boardDay = Calendar.gmtGregorian.date(from: DateComponents(year: 2026, month: 11, day: 16, hour: 12)) ?? .distantPast

    /// A date written for a section whose data was written on `writtenOn`,
    /// as many days from today as it was from that day.
    static func date(_ date: Date, writtenOn: Date) -> Date {
        guard let today else { return date }
        let calendar = Calendar.gmtGregorian
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: writtenOn), to: calendar.startOfDay(for: today)).day ?? 0
        return calendar.date(byAdding: .day, value: days, to: date) ?? date
    }

    /// "Oct 21", for the sentences that name a day.
    static func dayText(_ date: Date) -> String {
        var style = Date.FormatStyle(locale: Locale(identifier: "en_US"), timeZone: .gmt).month(.abbreviated).day()
        style.calendar = .gmtGregorian
        return date.formatted(style)
    }

    // MARK: - Who wrote it

    /// What a suggestion of the sample says it comes from.
    static let origin = "Sample"

    /// The sample's suggestions come from "Sample"; in DEBUG scenes, from
    /// the assistant the boards show.
    static var client: String { isOpen ? origin : "Claude Code" }

    /// Whether `client` is the sample itself, not an assistant's name.
    static func isOrigin(_ client: String) -> Bool { client == origin }
}
