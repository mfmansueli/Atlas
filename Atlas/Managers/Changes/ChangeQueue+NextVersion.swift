//
//  ChangeQueue+NextVersion.swift
//  Atlas
//

import Foundation

// The next versions started on this Mac, and the changes that wait for
// them: starting one, its number, giving it up, and handing it over once
// App Store Connect has it. None of this asks App Store Connect for
// anything.
extension ChangeQueue {
    func drafts(for appID: StoreApp.ID) -> [StoreVersionDraft] {
        drafts.filter { $0.appID == appID }
    }

    func draft(for appID: StoreApp.ID, platform: String) -> StoreVersionDraft? {
        drafts.first { $0.isFor(appID, platform: platform) }
    }

    /// The changes written for a draft, without the one that creates it.
    func changes(waitingFor draft: StoreVersionDraft) -> [PendingChange] {
        changes.filter { draft.queuedVersion.isTied($0) }
    }

    /// The languages `version` gets that the one before doesn't have, whose
    /// page can go now: the change that makes each, by App Store Connect
    /// code.
    func newPages(for version: QueuedAppVersion) -> [String: PendingChange.ID] {
        let builder = version.listingBuilder
        var pages: [String: PendingChange.ID] = [:]
        for change in changes where version.isTied(change) && !change.isBlocked && builder.level(of: change) == .version {
            guard let code = ListingChangeBuilder.newLocaleCodes(in: [change], appID: version.appID).first else { continue }
            pages[code] = change.id
        }
        return pages
    }

    /// Starts writing the next version. Nothing is queued for it: that
    /// comes with its first change. One already started stays as it is.
    func startDraft(_ draft: StoreVersionDraft) {
        guard self.draft(for: draft.appID, platform: draft.platform) == nil else { return }
        updateDrafts { drafts, _ in drafts.append(draft) }
    }

    /// Queues what was written for `version`, a next one App Store Connect
    /// doesn't have: each change that goes into it waits with it, and the
    /// first one starts it. Nil `version`: they're written to what App Store
    /// Connect has. `always` ties changes that name nothing of the version
    /// (the app's content rights).
    func upsert(contentsOf changes: [PendingChange], waitingFor version: QueuedAppVersion?, always: Bool = false, showsPlatform: Bool = false) {
        guard let version else { return upsert(contentsOf: changes) }
        let tied = changes.map { version.tie($0, always: always) }
        if tied.contains(where: version.isTied) {
            startDraft(StoreVersionDraft(appID: version.appID, version: version.version, showsPlatform: showsPlatform))
        }
        upsert(contentsOf: tied)
    }

    /// New screenshots wait for `version`, which App Store Connect doesn't
    /// have: they start it like its first text does, and "Create version
    /// 1.4" waits with them. They aren't changes of the queue
    /// (`ScreenshotPushPlan`), so the draft says they're there.
    func imagesWait(for version: QueuedAppVersion, showsPlatform: Bool = false) {
        startDraft(StoreVersionDraft(appID: version.appID, version: version.version, showsPlatform: showsPlatform))
        setHasImages(true, appID: version.appID) { $0.platform == version.platform }
    }

    /// None of the app's screenshots wait for a next version any more.
    func imagesLeft(for appID: StoreApp.ID) {
        setHasImages(false, appID: appID) { _ in true }
    }

    private func setHasImages(_ hasImages: Bool, appID: StoreApp.ID, where isIncluded: (StoreVersionDraft) -> Bool) {
        updateDrafts { drafts, _ in
            for index in drafts.indices where drafts[index].appID == appID && isIncluded(drafts[index]) {
                drafts[index].hasImages = hasImages
            }
        }
    }

    /// Another number for a version App Store Connect doesn't have: its
    /// texts, their sources and their dates stay.
    func renumberDraft(for appID: StoreApp.ID, platform: String, to versionString: String) {
        guard let old = draft(for: appID, platform: platform), old.version.versionString != versionString else { return }
        var new = old
        new.version.versionString = versionString
        let tied = changes(waitingFor: old)
        let renumbered = Dictionary(uniqueKeysWithValues: tied.map {
            ($0.id, StoreVersionDraftRules.renumbered($0, from: old.queuedVersion, to: new.queuedVersion))
        })
        updateDrafts(moved: renumbered.mapValues(\.id)) { drafts, changes in
            drafts = drafts.map { $0 == old ? new : $0 }
            changes = changes.compactMap { change in
                // The creation is made again with the new number.
                guard change.id != old.changeID else { return new.isCreated ? nil : new.creationChange }
                return renumbered[change.id] ?? change
            }
        }
    }

    /// Gives a next version up: the draft and everything written for it.
    func discardDraft(for appID: StoreApp.ID, platform: String) {
        guard let draft = draft(for: appID, platform: platform) else { return }
        let tied = Set(changes(waitingFor: draft).map(\.id))
        updateDrafts { drafts, changes in
            drafts.removeAll { $0 == draft }
            changes.removeAll { tied.contains($0.id) || $0.id == draft.changeID }
        }
    }

    /// App Store Connect has the version now, with `versionString` as its
    /// number: nothing creates it any more. What's still queued for it goes
    /// out by that number until `apply(_:)` gives it
    /// the real IDs; with nothing queued, the draft is done. `isLocked`
    /// while the version is with Apple.
    func draftWasCreated(for appID: StoreApp.ID, platform: String, as versionString: String, isLocked: Bool = false) {
        renumberDraft(for: appID, platform: platform, to: versionString)
        guard let draft = draft(for: appID, platform: platform) else { return }
        let isEmpty = changes(waitingFor: draft).isEmpty
        updateDrafts { drafts, changes in
            guard let index = drafts.firstIndex(of: draft) else { return }
            if isEmpty { drafts.remove(at: index) } else { drafts[index].isCreated = true }
            changes = changes.map { StoreVersionDraftRules.afterCreation($0, of: draft.queuedVersion, isLocked: isLocked) }
        }
    }

    /// App Store Connect doesn't have a version a push made: it was deleted
    /// there, or isn't listed yet. It's created again if it has to be (a
    /// push finds one that's there).
    func draftIsMissing(for appID: StoreApp.ID, platform: String) {
        guard let draft = draft(for: appID, platform: platform), draft.isCreated else { return }
        let version = draft.queuedVersion
        updateDrafts { drafts, changes in
            guard let index = drafts.firstIndex(of: draft) else { return }
            drafts[index].isCreated = false
            changes = changes.map { change in
                guard version.isTied(change) else { return change }
                return version.tie(StoreVersionDraftRules.afterCreation(change, of: version, isLocked: false), always: true)
            }
        }
    }

    /// Puts a move's changes in place of the ones it replaces: what waited
    /// for a draft writes to App Store Connect's version now. A draft that
    /// was created goes with its last change.
    func apply(_ move: StoreVersionDraftMove) {
        guard !move.isEmpty else { return }
        updateDrafts(moved: move.newIDs) { drafts, changes in
            let position = changes.firstIndex { move.replaced.contains($0.id) } ?? changes.endIndex
            let new = Set(move.changes.map(\.id))
            let before = changes[..<position].filter { !new.contains($0.id) }
            let after = changes[position...].filter { !move.replaced.contains($0.id) && !new.contains($0.id) }
            changes = before + move.changes + after
            drafts.removeAll { draft in draft.isCreated && !changes.contains(where: draft.queuedVersion.isTied) }
        }
    }
}
