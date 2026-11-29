//
//  BlockerNextUpSource.swift
//  Atlas
//

import Foundation

/// The version that can't be submitted yet, as one item at the top of
/// Next up (board 97): “1.2.2 can’t be submitted · 4 answers”. It reads the
/// same list the version card and the Submit sheet do (`SubmissionFacts`).
struct BlockerNextUpSource: NextUpSource {
    var versionString: String
    var blockers: [SubmissionBlocker]

    func entries(in _: NextUpContext) -> [NextUpEntry] {
        guard let first = blockers.first else { return [] }
        let answers = Self.answerCount(blockers)
        let onlyAnswers = blockers.allSatisfy(Self.isAnswer)
        var pills: [NextUpEntry.Pill] = []
        if answers > 0 { pills.append(NextUpEntry.Pill(text: Self.answersText(answers), style: .warning)) }
        let action = Self.action(for: first)
        let phrases = blockers.map(\.phrase).formatted(.list(type: .and))
        return [NextUpEntry(
            id: "blocker.\(versionString)",
            impact: .blocksAppReview,
            // What stops the submission leads, whatever came in later.
            date: .distantFuture,
            tone: .warn,
            systemImage: "exclamationmark.triangle.fill",
            title: String(localized: "\(versionString) can’t be submitted", comment: "kind:title · Next up, a version with blockers"),
            why: onlyAnswers ? Self.answersWhy(blockers) : String(localized: "To submit, \(phrases)."),
            pills: pills,
            action: action,
            menuDetail: answers > 0 && onlyAnswers ? "\(Self.answersText(answers)) · \(action.title)" : action.title
        )]
    }

    /// Age Rating questions and App Compliance regulations to answer.
    static func answerCount(_ blockers: [SubmissionBlocker]) -> Int {
        blockers.reduce(0) { total, blocker in
            switch blocker {
            case let .ageRating(unanswered): total + unanswered.count
            case let .appCompliance(toAnswer, _): total + toAnswer
            default: total
            }
        }
    }

    /// "4 answers", the pill and the version card's line.
    static func answersText(_ count: Int) -> String {
        count == 1
            ? String(localized: "1 answer", comment: "kind:pill · Next up, answers a version waits on")
            : String(localized: "\(count) answers", comment: "kind:pill · Next up, answers a version waits on")
    }

    private static func isAnswer(_ blocker: SubmissionBlocker) -> Bool {
        switch blocker {
        case .ageRating: true
        case let .appCompliance(toAnswer, _): toAnswer > 0
        default: false
        }
    }

    /// "3 Age Rating questions and App Compliance have no answer yet."
    private static func answersWhy(_ blockers: [SubmissionBlocker]) -> String {
        let ageRating = blockers.reduce(0) { total, blocker in
            if case let .ageRating(unanswered) = blocker { return total + unanswered.count }
            return total
        }
        let compliance = blockers.contains { if case .appCompliance = $0 { true } else { false } }
        switch (ageRating, compliance) {
        case (0, _):
            return String(localized: "App Compliance has no answer yet.", comment: "kind:description · Next up, why a version can’t be submitted")
        case (1, false):
            return String(localized: "1 Age Rating question has no answer yet.", comment: "kind:description · Next up, why a version can’t be submitted")
        case (_, false):
            return String(
                localized: "\(ageRating) Age Rating questions have no answer yet.", comment: "kind:description · Next up, why a version can’t be submitted"
            )
        case (1, true):
            return String(
                localized: "1 Age Rating question and App Compliance have no answer yet.",
                comment: "kind:description · Next up, why a version can’t be submitted"
            )
        default:
            return String(
                localized: "\(ageRating) Age Rating questions and App Compliance have no answer yet.",
                comment: "kind:description · Next up, why a version can’t be submitted"
            )
        }
    }

    /// Answer… on a question, the Submit sheet for the build and the
    /// encryption answer, Fix… for the rest.
    private static func action(for blocker: SubmissionBlocker) -> NextUpAction {
        let effect: NextUpEffect = switch blocker.destination {
        case .submitSheet: .submitSheet
        case let .section(section, intent): .open(section, intent)
        case .reviewPush: .reviewPush
        }
        let title = switch blocker {
        case .ageRating, .appCompliance, .encryption: String(localized: "Answer…", comment: "kind:button · Next up")
        case .build: String(localized: "Submit…")
        default: String(localized: "Fix…")
        }
        return NextUpAction(title: title, style: .tinted, effect: effect)
    }
}
