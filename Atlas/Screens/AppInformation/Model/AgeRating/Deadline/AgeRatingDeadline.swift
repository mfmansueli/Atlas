//
//  AgeRatingDeadline.swift
//  Atlas
//

import Foundation

/// Apple's date for two new age rating answers: "for all apps by January
/// 12, 2027", with or without an update (App Store Connect's release notes,
/// November 19, 2026). An app that's only on the App Store has to give them
/// too, so the Overview, Next up, the sidebar and Age Rating name the day.
/// After it they still ask: only the words change.
struct AgeRatingDeadline: Hashable, Sendable {
    /// Dating and Relationships, and Shared Location.
    static let questions: [AgeRatingQuestion] = [.datingAndRelationships, .sharedLocation]

    static let lastDayISO = "2027-01-12"

    /// The start of the last day to answer, where the person is.
    static func lastDay(in calendar: Calendar = .gregorianHere) -> Date {
        calendar.date(from: DateComponents(year: 2027, month: 1, day: 12)) ?? .distantFuture
    }

    /// The ones without an answer, in the questionnaire's order.
    let open: [AgeRatingQuestion]
    let isPast: Bool
    /// The day needs its year: a later one has started.
    private let isLaterYear: Bool

    /// Nil when nothing is left to answer, or before the answers were read.
    init?(unanswered: [AgeRatingQuestion]?, now: Date) {
        let open = Self.questions.filter { unanswered?.contains($0) == true }
        guard !open.isEmpty else { return nil }
        self.open = open
        let calendar = Calendar.gregorianHere
        let lastDay = Self.lastDay(in: calendar)
        isPast = calendar.startOfDay(for: now) > lastDay
        isLaterYear = calendar.component(.year, from: now) > calendar.component(.year, from: lastDay)
    }

    var count: Int { open.count }

    // MARK: - The day

    /// "January 12"; with the year once a later one has started.
    var day: String { Self.lastDay().formatted(style(.wide)) }

    /// "Jan 12", for a card's status.
    var shortDay: String { Self.lastDay().formatted(style(.abbreviated)) }

    private func style(_ month: Date.FormatStyle.Symbol.Month) -> Date.FormatStyle {
        let style = Date.FormatStyle.dateTime.month(month).day()
        return isLaterYear ? style.year() : style
    }
}
