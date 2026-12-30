//
//  InAppEventEditing.swift
//  Atlas
//

import Foundation

/// What App Store Connect lets change on an event besides its texts and
/// art, by its state and, once it's approved, by the clock (App Store
/// Connect Help, "Manage events"):
///
/// - a draft, one ready for review or a rejected one: everything;
/// - with App Review: nothing until it's taken out of review;
/// - approved: priority and dates;
/// - its card on the App Store: the start and the end;
/// - started: the end;
/// - over: nothing.
struct InAppEventEditing: Hashable, Sendable {
    let dates: Set<InAppEventDateField>
    let details: Set<InAppEventDetail>
    /// Why the dates left out can't change; nil when all can, or none.
    let note: String?

    init(_ event: InAppEvent, now: Date) {
        guard !event.state.isEditable else {
            self.init(dates: Set(InAppEventDateField.allCases), details: Set(InAppEventDetail.allCases))
            return
        }
        guard event.state == .approved || event.state == .published, !Self.hasPassed(\.eventEnd, event, now) else {
            self.init(dates: [], details: [])
            return
        }
        if Self.hasPassed(\.eventStart, event, now) {
            self.init(
                dates: [.eventEnd], details: [],
                note: String(localized: "The event has started: only its end can change.", comment: "kind:hint · an In-App Event’s dates")
            )
        } else if event.state == .published || Self.hasPassed(\.publishStart, event, now) {
            self.init(
                dates: [.eventStart, .eventEnd], details: [],
                note: String(localized: "Its card is on the App Store: only the start and end can change.", comment: "kind:hint · an In-App Event’s dates")
            )
        } else {
            self.init(dates: Set(InAppEventDateField.allCases), details: [.priority])
        }
    }

    private init(dates: Set<InAppEventDateField>, details: Set<InAppEventDetail>, note: String? = nil) {
        self.dates = dates
        self.details = details
        self.note = note
    }

    /// Whether a date has passed in any of the event's schedules.
    private static func hasPassed(_ date: KeyPath<InAppEventSchedule, Date?>, _ event: InAppEvent, _ now: Date) -> Bool {
        event.schedules.contains { schedule in schedule[keyPath: date].map { $0 <= now } ?? false }
    }

    /// The names `propose_event_details` takes now, in their order.
    var names: [String] {
        InAppEventDetail.allCases.filter(details.contains).map(\.rawValue) + InAppEventDateField.allCases.filter(dates.contains).map(\.rawValue)
    }

    /// Why nothing of `event` can change in its state; nil when something
    /// can.
    static func stateProblem(of event: InAppEvent) -> String? {
        let name = event.referenceName
        switch event.state {
        case .draft, .readyForReview, .rejected, .approved, .published:
            return nil
        case .waitingForReview, .inReview, .accepted:
            return String(
                localized: "“\(name)” is with App Review. Take it out of review in App Store Connect to change it.",
                comment: "kind:hint · an In-App Event’s details"
            )
        case .past, .archived:
            return String(localized: "“\(name)” is over, so it can’t change.", comment: "kind:hint · an In-App Event’s details")
        }
    }
}
