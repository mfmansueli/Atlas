//
//  WorkspaceToast+GoesLive.swift
//  Atlas
//

import Foundation

// After a push, when some of it waits for a version's review (board 98):
// "Pushed 6 changes. 4 go live after 1.2.2’s review." · Show in Activity.
// A push that's all live at once keeps the usual words.
extension WorkspaceToast {
    /// How recent a record has to be to belong to the push that just ended.
    static let justPushed: TimeInterval = 10 * 60

    /// The toast for `appIDs`' newest pushes, or nil when nothing waits.
    static func goesLive(
        appIDs: Set<StoreApp.ID>, records: [PushRecord], liveDates: ChangeLiveDates = .current, now: Date = .now
    ) -> WorkspaceToast? {
        let newest = appIDs.compactMap { appID in
            records.filter { $0.appID == appID && now.timeIntervalSince($0.date) < justPushed }.max { $0.date < $1.date }
        }
        let pushed = newest.reduce(0) { $0 + $1.succeededCount }
        let waiting = newest.flatMap { ChangeLog.changes(in: $0, liveDates: liveDates) }.filter { !$0.isLive }
        guard pushed > 0, let version = waiting.first?.waitingVersion else { return nil }
        let count = waiting.reduce(0) { $0 + $1.changeCount }
        let text = if pushed == 1 {
            String(localized: "Pushed 1 change. It goes live after \(version)’s review.", comment: "kind:toast · after a push, board 98")
        } else if count == 1 {
            String(localized: "Pushed \(pushed) changes. 1 goes live after \(version)’s review.", comment: "kind:toast · after a push, board 98")
        } else {
            String(localized: "Pushed \(pushed) changes. \(count) go live after \(version)’s review.", comment: "kind:toast · after a push, board 98")
        }
        return WorkspaceToast(
            message: ToastMessage(text: text, actionTitle: String(localized: "Show in Activity", comment: "kind:button · toast")),
            action: .showInActivity(newest.count == 1 ? newest.first?.id : nil)
        )
    }
}
