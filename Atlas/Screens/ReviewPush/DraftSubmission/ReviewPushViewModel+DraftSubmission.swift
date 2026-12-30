//
//  ReviewPushViewModel+DraftSubmission.swift
//  Atlas
//

import Foundation

/// What waits in a draft submission, among the changes and images shown.
extension ReviewPushViewModel {
    /// The apps to check, each with the versions whose screenshots can't
    /// go; it changes when there's something new to look for.
    var draftChecks: [DraftSubmissionCheck] {
        let plans = Dictionary(grouping: screenshotPlans.filter { !$0.canPush && !$0.groups.isEmpty }, by: \.appID)
        let apps = Set(scopedChanges.map(\.appID)).union(plans.keys)
        return apps.sorted().compactMap { appID in
            let versions = (plans[appID] ?? []).compactMap(\.version.id)
            let owners = DraftSubmissionCenter.owners(of: queue.changes(for: appID), versions: versions)
            return owners.isEmpty ? nil : DraftSubmissionCheck(appID: appID, versions: versions, owners: owners)
        }
    }

    func checkDrafts() async {
        guard push.phase == .idle else { return }
        for check in draftChecks {
            await drafts.check(appID: check.appID, versions: check.versions)
        }
    }
}
