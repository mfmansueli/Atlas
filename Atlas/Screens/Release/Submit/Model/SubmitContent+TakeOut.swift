//
//  SubmitContent+TakeOut.swift
//  Atlas
//

import Foundation

extension SubmitContent {
    /// "Take Mood Calendar out?": what leaves, what goes ahead, and where
    /// it goes back to.
    static func takeOut(_ item: ReviewSubmissionItem, of submission: VersionSubmission, facts: SubmitFacts) -> SubmitContent {
        let name = facts.name(of: item)
        let others = facts.shownItems(of: submission).filter { $0.id != item.id }
        let held = others.contains { $0.state == .rejected }
        let isApproved = !held && !others.contains { $0.state != .accepted && $0.state != .approved }
        let version = others.first { $0.part.kind == .version }?.name
        let goes = switch (isApproved, version) {
        case let (true, version?) where others.count > 1:
            String(localized: "The other \(others.count) are approved, and you can release \(version).", comment: "kind:confirmation · Take It Out, 4 others, 1.4")
        case let (true, version?):
            String(localized: "\(version) is approved, and you can release it.", comment: "kind:confirmation · Take It Out, 1.4")
        case (true, nil):
            String(localized: "The rest is approved.", comment: "kind:confirmation · Take It Out")
        case (false, _) where held:
            String(localized: "The rest still waits for what else Apple rejected.", comment: "kind:confirmation · Take It Out")
        case (false, _):
            String(localized: "The rest goes on in the review.", comment: "kind:confirmation · Take It Out")
        }
        let back = String(
            localized: "\(name) goes back to \(place(of: item)), where you can fix it and send it again.",
            comment: "kind:confirmation · Take It Out, an item’s name and its section"
        )
        return SubmitContent(
            title: String(localized: "Take \(name) out?", comment: "kind:confirmation · Take It Out, an item’s name"), sentence: "\(goes) \(back)", footer: "",
            buttons: [
                SubmitButton(id: "back", title: String(localized: "Cancel"), role: .secondary, action: .back),
                SubmitButton(
                    id: "takeOut", title: String(localized: "Take It Out", comment: "kind:button · Take It Out"), role: .primary,
                    action: .takeOut(submission.id, item.id)
                ),
            ]
        )
    }

    /// Where it goes back to: "In-App Events".
    static func place(of item: ReviewSubmissionItem) -> String {
        (SubmitInsideBuilder.home(of: item, name: "").section ?? .overview).title
    }
}
