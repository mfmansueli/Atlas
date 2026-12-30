//
//  SubmitNote.swift
//  Atlas
//

import Foundation

/// The sheet's one neutral note: "One answer for all 5".
struct SubmitNote: Hashable, Sendable {
    var title: String
    var text: String
    var button: SubmitRow.Button?

    /// Always there before two or more go: Apple approves them together.
    static func oneAnswer(_ count: Int) -> SubmitNote {
        guard count > 2 else {
            return SubmitNote(
                title: String(localized: "One answer for both", comment: "kind:title · Submit sheet, a review of 2 things"),
                text: String(
                    localized: "Apple approves them together. If it rejects one, the other waits for it.",
                    comment: "kind:description · Submit sheet, a review of 2 things"
                )
            )
        }
        return SubmitNote(
            title: String(localized: "One answer for all \(count)", comment: "kind:title · Submit sheet, a review of 3 or more things"),
            text: String(
                localized: "Apple approves them together. If it rejects one, the others wait for it.",
                comment: "kind:description · Submit sheet, a review of 3 or more things"
            )
        )
    }
}
