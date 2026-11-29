//
//  WatchCenter+Notices.swift
//  Atlas
//

import Foundation

// The findings no assistant takes (`WatchSignalKind.isLocalOnly`): a
// version that can't be submitted yet, one App Review sent back. Atlas
// tells the person itself, once, and again a week later while it lasts.
extension WatchCenter {
    /// Posts a needs-you notification for each local-only finding of the
    /// plan that's due (`WatchLedger.isNoticeDue`).
    func notifyLocalOnly(_ plan: WatchPlan, inputs: [WatchInputs]) {
        let date = now()
        for app in plan.apps {
            guard let input = inputs.first(where: { $0.appID == app.appID }) else { continue }
            for decision in app.decisions where decision.verdict == .localOnly {
                let identity = decision.signal.identity
                guard WatchLedger.isNoticeDue(record(identity, appID: app.appID), now: date),
                      let notice = WatchLocalNotice(signal: decision.signal, inputs: input)
                else { continue }
                notifier.post(.needsYou, title: notice.title, body: notice.body, identifier: notice.identifier)
                update(app.appID) { WatchLedger.markNoticed(identity, in: &$0, now: date) }
            }
        }
    }

    /// The version that can't be submitted yet in each app the last check
    /// saw, for the menu bar's "Needs you".
    func blockedVersion(for appID: StoreApp.ID) -> (versionString: String, blockers: [SubmissionBlocker])? {
        guard let app = lastPlan?.apps.first(where: { $0.appID == appID }), app.isBlocked, let version = app.versionString else { return nil }
        return (version, app.blockers)
    }
}
