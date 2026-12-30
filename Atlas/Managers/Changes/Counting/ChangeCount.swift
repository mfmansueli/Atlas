//
//  ChangeCount.swift
//  Atlas
//

import Foundation

/// How many changes a list has, the same everywhere Atlas says it: Review &
/// Push and its pill, a page's "3 not pushed", the sidebar, the menu bar,
/// a push's progress, Activity and what assistants read.
///
/// "Create version 1.4" is a step of the push that sends what goes in the
/// version, not a change somebody made, so it isn't counted. Asked for on
/// its own, with nothing else going in it, it's the change.
enum ChangeCount {
    /// The rows of `changes` that create a version for another one of them,
    /// or for images: `imagesWaitFor` has the creations screenshots wait
    /// for, which aren't changes of the queue.
    static func versionSteps(
        in changes: some Collection<PendingChange>, imagesWaitFor: Set<PendingChange.ID> = []
    ) -> Set<PendingChange.ID> {
        let creations = Set(changes.lazy.map(\.id).filter { $0.hasPrefix(NewAppVersionChangeBuilder.idPrefix) })
        guard !creations.isEmpty else { return [] }
        return creations.intersection(imagesWaitFor.union(changes.compactMap(\.dependsOn)))
    }

    /// `changes` without those steps.
    static func counted(_ changes: [PendingChange], imagesWaitFor: Set<PendingChange.ID> = []) -> [PendingChange] {
        let steps = versionSteps(in: changes, imagesWaitFor: imagesWaitFor)
        return steps.isEmpty ? changes : changes.filter { !steps.contains($0.id) }
    }
}
