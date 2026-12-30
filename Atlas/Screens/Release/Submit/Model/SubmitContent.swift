//
//  SubmitContent.swift
//  Atlas
//

import Foundation

/// What the Submit sheet shows on its list, or on what's inside a review:
/// a title, one sentence, the groups, one note and the footer. Made from
/// `SubmitFacts` alone (`SubmitContent+List`, `SubmitContent+Inside`).
struct SubmitContent: Hashable, Sendable {
    var title: String
    var sentence: String
    /// What Apple may reject the version for, over the groups.
    var caution: SubmitCaution?
    var groups: [SubmitGroup] = []
    var note: SubmitNote?
    /// The one fact on the footer's left.
    var footer: String
    var buttons: [SubmitButton] = []
    /// "4 selected", for VoiceOver when a checkbox changes.
    var goingTotal: String?

    var rows: [SubmitRow] { groups.flatMap(\.rows) }

    func row(_ id: String) -> SubmitRow? { rows.first { $0.id == id } }

    static var usualAnswer: String {
        guard !SampleStage.isOpen else { return SampleText.nothingReachesApple }
        return String(localized: "Apple usually answers in a day.", comment: "kind:description · Submit sheet’s footer")
    }

    static func closeButton(_ title: String, isPrimary: Bool) -> SubmitButton {
        SubmitButton(id: "close", title: title, role: isPrimary ? .primary : .secondary, action: .close)
    }
}
