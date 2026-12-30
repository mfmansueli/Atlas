//
//  StoreVersionDraftRules.swift
//  Atlas
//

import Foundation

/// How drafts and the queue stay in line, as values: when "Create version
/// 1.4" is in the queue, which draft a queued change belongs to, and what a
/// change looks like once its version has another number.
enum StoreVersionDraftRules {
    /// The queue with each draft's "Create version 1.4" where it belongs:
    /// right before the first change that waits for the version, or there
    /// because new screenshots do or someone asked for the version itself;
    /// gone when none does, and once App Store Connect has the version.
    static func settled(_ changes: [PendingChange], drafts: [StoreVersionDraft]) -> [PendingChange] {
        var settled = changes
        for draft in drafts {
            let id = draft.changeID
            let row = settled.firstIndex { $0.id == id }
            let firstTied = settled.firstIndex { $0.dependsOn == id }
            let belongs = !draft.isCreated && (draft.isRequested || draft.hasImages || firstTied != nil)
            if belongs, row == nil {
                settled.insert(draft.creationChange, at: firstTied ?? settled.endIndex)
            } else if !belongs, let row {
                settled.remove(at: row)
            }
        }
        return settled
    }

    /// The drafts a saved queue implies besides `drafts`: a version queued
    /// before drafts existed was asked for by name, and one whose creation
    /// is gone while its texts still wait was created by a push.
    static func adopting(_ changes: [PendingChange], drafts: [StoreVersionDraft]) -> [StoreVersionDraft] {
        var adopted = drafts
        func adopt(_ draft: StoreVersionDraft?) {
            guard let draft, !adopted.contains(where: { $0.isFor(draft.appID, platform: draft.platform) }) else { return }
            adopted.append(draft)
        }
        for change in changes {
            adopt(StoreVersionDraft(requestedBy: change))
        }
        for change in changes {
            var draft = draft(startedBy: change)
            draft?.isCreated = true
            adopt(draft)
        }
        return adopted
    }

    /// The draft of the version `change` waits for; nil when it writes into
    /// something App Store Connect already has.
    static func draft(startedBy change: PendingChange) -> StoreVersionDraft? {
        guard let dependsOn = change.dependsOn,
              let named = change.requests.lazy.flatMap({ QueuedVersionPlaceholder.all(in: $0) }).first
        else { return nil }
        let version = NewAppVersion(versionString: named.versionString, platform: named.platform)
        let draft = StoreVersionDraft(appID: change.appID, version: version, startedAt: change.createdAt)
        return draft.changeID == dependsOn ? draft : nil
    }

    /// The rows of a version App Store Connect has by now: nothing creates
    /// it any more, so what's left for it waits under its own number. While
    /// `isLocked`, Apple has the version and takes no changes to it, so a
    /// push skips them and the rows say why.
    static func afterCreation(_ change: PendingChange, of version: QueuedAppVersion, isLocked: Bool) -> PendingChange {
        guard version.isTied(change) else { return change }
        var waiting = change
        waiting.creation = nil
        if change.section != .screenshots { waiting.group = String(localized: "Store Page · Version \(version.versionString)") }
        let reason = lockedReason(version.versionString)
        if isLocked {
            waiting.blockedReason = change.blockedReason ?? reason
        } else if change.blockedReason == reason {
            waiting.blockedReason = nil
        }
        return waiting
    }

    static func lockedReason(_ versionString: String) -> String {
        String(
            localized: "Apple has version \(versionString). This goes out once it can change again.",
            comment: "kind:error · Review & Push row of a change for a version that's in review"
        )
    }

    /// `change`, written for `old`, waiting for the version under its new
    /// number instead: the same texts, sources and dates.
    static func renumbered(_ change: PendingChange, from old: QueuedAppVersion, to new: QueuedAppVersion) -> PendingChange {
        var moved = change.replacing(old.tokenReplacements(for: new))
        let suffix = " · \(old.versionString)"
        if moved.title.hasSuffix(suffix) { moved.title = moved.title.dropLast(suffix.count) + " · \(new.versionString)" }
        if change.section != .screenshots { moved.group = new.group }
        moved.creation?.title = new.creationTitle
        return moved
    }
}
