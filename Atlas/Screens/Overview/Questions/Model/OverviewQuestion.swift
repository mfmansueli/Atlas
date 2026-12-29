//
//  OverviewQuestion.swift
//  Atlas
//

import Foundation

/// One question Apple asks before a version can go, in plain words: what
/// it means, Apple's own name for it, the answers, and what each one
/// changes. Nothing is ever chosen for the person: these are their
/// statements to Apple.
struct OverviewQuestion: Identifiable, Hashable, Sendable {
    enum Subject: Hashable, Sendable {
        case ageRating(AgeRatingQuestion)
        case compliance(ComplianceRule)
    }

    struct Choice: Identifiable, Hashable, Sendable {
        /// The answer as it's kept: an `AgeRatingAnswer`, or "yes"/"no".
        var id: String
        var title: String
        var detail: String?
        /// What this answer changes on the App Store, under the choices.
        var note: String?
    }

    static let yesID = "yes"
    static let noID = "no"

    var subject: Subject
    /// "Can people share where they are with others?"
    var text: String
    /// What it covers, and what Apple calls it.
    var explanation: String
    var choices: [Choice]

    var id: String {
        switch subject {
        case let .ageRating(question): "ageRating.\(question.rawValue)"
        case let .compliance(rule): "compliance.\(rule.rawValue)"
        }
    }

    /// Where it's kept in App Information: "Age Rating".
    var topic: String {
        switch subject {
        case .ageRating: AppInformationPage.ageRating.title
        case .compliance: AppInformationPage.appCompliance.title
        }
    }

    var isAgeRating: Bool {
        if case .ageRating = subject { return true }
        return false
    }

    func choice(_ id: Choice.ID?) -> Choice? {
        choices.first { $0.id == id }
    }
}
