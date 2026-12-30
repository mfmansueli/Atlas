//
//  ChangeQueue+Count.swift
//  Atlas
//

import Foundation

// What the queue counts (`ChangeCount`): every place that says how many
// changes wait asks here, so they all say the same number.
extension ChangeQueue {
    /// Every app's.
    var totalCount: Int { count(of: changes) }

    func count(for appID: StoreApp.ID) -> Int {
        count(of: changes(for: appID))
    }

    func count(for appID: StoreApp.ID, section: AppWorkspaceSection) -> Int {
        count(of: changes(for: appID, section: section))
    }

    /// How many of `changes`, some of the queue's, count.
    func count(of changes: [PendingChange]) -> Int {
        counted(changes).count
    }

    /// `changes`, some of the queue's, without the versions that are only
    /// created for something else in the queue.
    func counted(_ changes: [PendingChange]) -> [PendingChange] {
        let steps = versionSteps
        return steps.isEmpty ? changes : changes.filter { !steps.contains($0.id) }
    }

    /// The "Create version 1.4" rows something else waits for.
    var versionSteps: Set<PendingChange.ID> {
        ChangeCount.versionSteps(in: changes, imagesWaitFor: Set(drafts.filter(\.hasImages).map(\.changeID)))
    }
}
