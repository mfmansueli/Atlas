//
//  AppTagQueueRule.swift
//  Atlas
//

import Foundation

/// The queue never holds changes that together would leave an app without
/// tags: the newest hide that would is blocked, with why, and goes again
/// once another tag stays. The page and assistants don't queue one like
/// that; two that each were fine can still meet here through Undo or
/// Restore Previous Values. A tag Apple took off the app is blocked too.
enum AppTagQueueRule {
    static func settled(_ changes: [PendingChange]) -> [PendingChange] {
        let appIDs = Set(changes.lazy.filter { $0.appTag != nil }.map(\.appID))
        guard !appIDs.isEmpty else { return changes }
        var changes = changes
        for appID in appIDs {
            settle(&changes, appID: appID)
        }
        return changes
    }

    /// App Store Connect's tags as just read, for the changes waiting.
    static func noting(shown: [String], known: [String], for appID: StoreApp.ID, in changes: inout [PendingChange]) {
        for index in changes.indices where changes[index].appID == appID && changes[index].appTag != nil {
            changes[index].appTag?.shownAtApple = shown
            let write = AppTagWrite(changes[index])
            changes[index].appTag?.isGone = write.map { !known.contains($0.tagID) }
        }
    }

    /// `pushed` reached App Store Connect: the others start from there.
    static func noting(pushed: PendingChange, in changes: inout [PendingChange]) {
        guard let write = AppTagWrite(pushed) else { return }
        for index in changes.indices where changes[index].appID == pushed.appID && changes[index].appTag != nil {
            changes[index].appTag?.shownAtApple.removeAll { $0 == write.tagID }
            if write.isShown { changes[index].appTag?.shownAtApple.append(write.tagID) }
        }
    }

    private static func settle(_ changes: inout [PendingChange], appID: StoreApp.ID) {
        let indices = changes.indices.filter { changes[$0].appID == appID && changes[$0].appTag != nil }
        var hides: [Int] = []
        // The change queued last was made with the newest list.
        let newest = indices.max { changes[$0].createdAt < changes[$1].createdAt }
        var shown = Set(newest.flatMap { changes[$0].appTag?.shownAtApple } ?? [])
        for index in indices {
            changes[index].blockedReason = nil
            guard let write = AppTagWrite(changes[index]) else { continue }
            if changes[index].appTag?.isGone == true {
                changes[index].blockedReason = AppTagProblem.gone(name(changes[index])).text
            } else if write.isShown {
                shown.insert(write.tagID)
            } else {
                hides.append(index)
            }
        }
        hides.sort { changes[$0].createdAt < changes[$1].createdAt }
        while let last = hides.last, shown.subtracting(hides.compactMap { AppTagWrite(changes[$0])?.tagID }).isEmpty {
            changes[last].blockedReason = AppTagProblem.last(name(changes[last])).text
            hides.removeLast()
        }
    }

    private static func name(_ change: PendingChange) -> String { change.appTag?.name ?? "" }
}
