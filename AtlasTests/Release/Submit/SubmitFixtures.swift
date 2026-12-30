//
//  SubmitFixtures.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// Board 107's example: Lumen 1.4 with two purchases, a page and an event.
enum SubmitFixtures {
    static let versionID = "v14"
    static let family = item(.subscription, "family", "Lumen Plus Family", .new, facts: "Subscription · $59.99 a year")
    static let monthly = item(.subscription, "monthly", "Lumen Plus Monthly", .newTexts, facts: "Name and description in 3 languages. The price stays.")
    static let diary = item(.productPage, "diary", "Private diary", .productPage, facts: "4 languages · 20 screenshots")
    static let mood = item(.event, "mood", "Mood Calendar", .event, facts: "Nov 24 – Dec 8 · 12 languages")
    static let all = [family, monthly, diary, mood]

    /// Nov 16, 2026, 12:00 in the device's calendar.
    static let now = Calendar.current.date(from: DateComponents(year: 2026, month: 11, day: 16, hour: 12)) ?? .now

    static func item(_ kind: ReviewItemKind, _ id: String, _ name: String, _ change: ReviewItem.Change, facts: String = "") -> ReviewItem {
        ReviewItem(kind: kind, ownerID: id, parts: [part(kind, id)], name: name, change: change, facts: facts)
    }

    static func part(_ kind: ReviewItemKind, _ id: String) -> ReviewItemPart {
        ReviewItemPart(kind: kind, resourceID: "\(id)-v")
    }

    static let versionPart = ReviewItemPart(kind: .version, resourceID: versionID)

    static func version(problem: ReviewItem.Problem? = nil) -> SubmitFacts.Version {
        SubmitFacts.Version(
            id: versionID, string: "1.4", build: "212", line: "What’s New in 12 languages, age rating and review notes", problem: problem,
            release: "You release 1.4 yourself, a few people at a time"
        )
    }

    static func facts(_ items: [ReviewItem] = all, version: SubmitFacts.Version? = version(), submissions: [VersionSubmission] = []) -> SubmitFacts {
        SubmitFacts(
            appName: "Lumen", version: version, items: items, submissions: submissions, names: names, liveVersion: "1.3", now: now
        )
    }

    static let names: [ReviewItemPart: String] = Dictionary(uniqueKeysWithValues: all.compactMap { item in item.parts.first.map { ($0, item.name) } })
        .merging([versionPart: "Lumen 1.4"]) { first, _ in first }

    /// A review waiting for Apple, each thing with its state.
    static func review(_ things: [(ReviewItemPart, ReviewSubmissionItem.State)]) -> VersionSubmission {
        review("with", things)
    }

    /// A review Apple has, each thing with its state.
    static func review(
        _ id: String, state: String = "WAITING_FOR_REVIEW", _ things: [(ReviewItemPart, ReviewSubmissionItem.State)]
    ) -> VersionSubmission {
        VersionSubmission(id: id, state: state, submitted: now, items: things.enumerated().map { index, thing in
            ReviewSubmissionItem(id: "\(id)-\(index)", part: thing.0, state: thing.1, name: thing.0 == versionPart ? "1.4" : nil)
        })
    }

    static func part(_ item: ReviewItem) -> ReviewItemPart { item.parts[0] }

    /// 1.4 with everything, the Mood Calendar in `mood`.
    static func together(
        _ state: String = "WAITING_FOR_REVIEW", others: ReviewSubmissionItem.State = .readyForReview, mood: ReviewSubmissionItem.State
    ) -> VersionSubmission {
        review("with", state: state, [
            (versionPart, others), (part(family), others), (part(monthly), others), (part(diary), others), (part(self.mood), mood),
        ])
    }
}
