//
//  ReviewRiskFollower.swift
//  Atlas
//

import Foundation
import Observation

/// Keeps the App Review risks of a window's apps true to what waits in
/// Review & Push, whoever changed it and whatever section shows. The
/// Overview, the Submit sheet, the sidebar's version card and Next Up read
/// `ReviewRiskCenter`'s last report; this is the one place that has it made
/// again. The open app always follows; another one does while what it read
/// is kept, else when it's opened. Refresh and a push read the open app
/// again.
@MainActor
@Observable
final class ReviewRiskFollower {
    /// Where it looks: one window's library, pushes and Refresh, and the
    /// loader over that window's services and queue (the Sample App has its
    /// own).
    @MainActor
    struct Window {
        let library: AppListViewModel
        let navigator: WorkspaceNavigator
        let push: PushController
        let loader: ReviewRiskFactsLoader

        var moment: Moment {
            let appID = library.selectedApp?.id
            return Moment(
                changes: loader.changes.changes.filter(ReviewRiskQueueStamp.isRead),
                appID: appID,
                compliance: appID.map { loader.services.appInformation.notes.notes(for: $0).compliance } ?? ComplianceAnswers(),
                refreshCount: navigator.refreshCount,
                isPushing: push.phase == .running
            )
        }
    }

    /// Everything that can put a report out of date, at one moment.
    struct Moment: Hashable, Sendable {
        /// Every app's changes the checks read.
        var changes: [PendingChange] = []
        /// The open app, and its App Compliance answers.
        var appID: StoreApp.ID?
        var compliance = ComplianceAnswers()
        var refreshCount = 0
        var isPushing = false
    }

    /// Opening the Overview checks again what was read before this.
    static let maximumAge: TimeInterval = 24 * 3600

    /// Set as the window appears.
    @ObservationIgnored var window: Window?
    @ObservationIgnored private let center: ReviewRiskCenter
    /// The moment reacted to last; one during a push isn't.
    @ObservationIgnored private var last: Moment?
    @ObservationIgnored private var hasPushed = false

    init(center: ReviewRiskCenter = .shared) {
        self.center = center
    }

    // MARK: - Following

    /// Follows the window for as long as it's there.
    func follow() async {
        guard let window else { return }
        for await moment in Observations({ window.moment }) {
            react(to: moment)
        }
    }

    func react(to moment: Moment) {
        guard let window else { return }
        // What's pushed leaves the queue one by one, before Apple is read
        // again: it counts once the push ends.
        guard !moment.isPushing else {
            hasPushed = true
            return
        }
        let old = last
        let isAfterPush = hasPushed
        last = moment
        hasPushed = false
        guard moment != old else { return }
        var changed: Set<StoreApp.ID> = []
        if let old {
            changed = Self.changedApps(from: old, to: moment)
            if moment.refreshCount != old.refreshCount || isAfterPush && Self.isShorter(moment, than: old) { center.forgetReads() }
        }
        for app in window.library.apps where app.id != moment.appID && changed.contains(app.id) {
            center.follow(app, loader: window.loader, mayRead: false)
        }
        guard let app = window.library.apps.first(where: { $0.id == moment.appID }) else { return }
        if changed.contains(app.id) || center.isBehind(app.id, stamp: window.loader.queueStamp(for: app.id)) {
            center.follow(app, loader: window.loader)
        }
    }

    private static func changedApps(from old: Moment, to new: Moment) -> Set<StoreApp.ID> {
        let before = Dictionary(grouping: old.changes, by: \.appID)
        let now = Dictionary(grouping: new.changes, by: \.appID)
        var changed = Set(before.keys).union(now.keys).filter { before[$0] != now[$0] }
        if let appID = new.appID, appID == old.appID, new.compliance != old.compliance { changed.insert(appID) }
        return changed
    }

    /// Something left the queue: after a push, App Store Connect has it.
    private static func isShorter(_ new: Moment, than old: Moment) -> Bool {
        !Set(old.changes.map(\.id)).isSubset(of: new.changes.map(\.id))
    }

    // MARK: - The Overview

    /// On opening the Overview: the app's first check, or one older than a
    /// day.
    func checkIfOld(_ app: StoreApp) async {
        if let checked = center.lastReport(for: app.id)?.checkedAt, center.now().timeIntervalSince(checked) < Self.maximumAge { return }
        await checkAgain(app)
    }

    /// Reads `app` again, links included.
    func checkAgain(_ app: StoreApp) async {
        guard let window else { return }
        await center.check(app, loader: window.loader, refresh: true)
    }
}
