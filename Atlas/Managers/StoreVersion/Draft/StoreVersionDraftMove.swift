//
//  StoreVersionDraftMove.swift
//  Atlas
//

import Foundation

/// Changes written for one version, rewritten for another: a local next
/// version's onto App Store Connect's own once it's there, and texts still
/// queued for the version on the App Store onto the next one, since Apple
/// takes them only there. Each keeps its value, its source, when it was
/// written and what an assistant said about it. `ChangeQueue.apply(_:)`
/// puts them in.
struct StoreVersionDraftMove {
    /// The changes that go away: rewritten, or already what the other
    /// version says.
    private(set) var replaced: Set<PendingChange.ID> = []
    /// What takes their place, in order.
    private(set) var changes: [PendingChange] = []
    /// Each old id and the one that carries on.
    private(set) var newIDs: [PendingChange.ID: PendingChange.ID] = [:]

    var isEmpty: Bool { replaced.isEmpty }

    /// Store Page texts, laid on `content`'s own: every change comes back
    /// with that version's text as its old value, a conflict check and a way
    /// back, and one that already is its text drops out. What `content`
    /// can't take now isn't touched. `version` ties them when `content` is a
    /// local next version.
    static func storePage(
        _ changes: [PendingChange], writtenFor old: ListingChangeBuilder, onto content: StorePageContent, tying version: QueuedAppVersion? = nil
    ) -> StoreVersionDraftMove {
        var move = StoreVersionDraftMove()
        var listing = content.listing()
        let movable = changes.filter { change in
            switch old.level(of: change) {
            case .app: listing.canEdit(.name)
            case .version: listing.canEdit(.description)
            case nil: false
            }
        }
        guard !movable.isEmpty else { return move }
        var new = ListingChangeBuilder(appID: old.appID, ids: content.ids, versionString: content.version.versionString)
        new.platformTitle = content.version.otherPlatformTitle
        // A page that has no text yet is still created.
        new.newPages = Set(movable.compactMap { change in old.keys(of: change).flatMap { $0.fields.isEmpty ? $0.locale : nil } })
        old.apply(movable, to: &listing)
        for change in new.changes(for: listing) {
            guard let keys = new.keys(of: change) else { continue }
            let origins = movable.filter { origin in
                guard old.level(of: origin) == new.level(of: change), let written = old.keys(of: origin), written.locale == keys.locale else { return false }
                return written.fields.isEmpty || !Set(written.fields).isDisjoint(with: keys.fields)
            }
            guard let first = origins.first else { continue }
            var moved = change
            moved.createdAt = origins.map(\.createdAt).min() ?? first.createdAt
            moved.layers = first.layers
            moved.awaitingAcceptance = first.awaitingAcceptance
            move.changes.append(version?.tie(moved) ?? moved)
            for origin in origins where move.newIDs[origin.id] == nil {
                move.newIDs[origin.id] = moved.id
            }
        }
        move.replaced = Set(movable.map(\.id))
        return move
    }

    /// App Information's changes for `version`, onto `content`, App Store
    /// Connect's own: its copyright, release option and App Review details
    /// come back laid on that version's (`AppInformationChangeBuilder.laying`),
    /// and one it already has drops out. One that still names something
    /// unknown, like App Review details that don't exist yet, goes on
    /// waiting for the push to fill it in.
    static func appInformation(_ changes: [PendingChange], writtenFor version: QueuedAppVersion, onto content: AppInformationContent) -> StoreVersionDraftMove {
        var move = StoreVersionDraftMove()
        let builder = AppInformationChangeBuilder(appID: version.appID, ids: content.ids, versionString: content.version?.versionString)
        let replacements = version.tokenReplacements(with: content.ids)
        for change in changes where builder.owns(change) {
            let named = change.replacing(replacements)
            guard !version.mentions(named) else {
                if named != change { move.keep(named, for: change) }
                continue
            }
            if let laid = builder.laying(untied(named, versionString: version.versionString), on: content) {
                move.keep(laid, for: change)
            } else {
                move.replaced.insert(change.id)
            }
        }
        return move
    }

    /// App Previews changed by hand for `version`, onto the localizations
    /// App Store Connect made with it. Which of its copies each one is, the
    /// push finds out (`AppPreviewSetPush.Content.carried(onto:)`).
    static func appPreviews(_ changes: [PendingChange], writtenFor version: QueuedAppVersion, onto ids: ListingResourceIDs) -> StoreVersionDraftMove {
        var move = StoreVersionDraftMove()
        for change in changes where AppPreviewHandChange.isChange(change) {
            var moved = change.replacing(version.tokenReplacements(with: ids))
            guard moved != change, !version.mentions(moved) else { continue }
            moved.dependsOn = nil
            if change.blockedReason == StoreVersionDraftRules.lockedReason(version.versionString) { moved.blockedReason = nil }
            move.keep(moved, for: change)
        }
        return move
    }

    /// App Previews queued for `live`, the version on the App Store since,
    /// onto the next one: App Store Connect's own, or `version` on this Mac.
    static func appPreviews(
        _ changes: [PendingChange], writtenFor live: ListingResourceIDs, onto next: ListingResourceIDs, tying version: QueuedAppVersion? = nil
    ) -> StoreVersionDraftMove {
        var move = StoreVersionDraftMove()
        for change in changes {
            guard var content = AppPreviewHandChange.content(of: change), content.originals != nil,
                  let locale = live.versionLocalizations.first(where: { $0.value == content.localizationID })?.key,
                  let localizationID = next.versionLocalizations[locale]
            else { continue }
            content.localizationID = localizationID
            content.isFromVersionBefore = true
            var moved = change
            moved.requests = [AppPreviewSetPush(content).request]
            moved.blockedReason = nil
            move.keep(version?.tie(moved) ?? moved, for: change)
        }
        return move
    }

    /// `moved` takes the place of `change`.
    private mutating func keep(_ moved: PendingChange, for change: PendingChange) {
        replaced.insert(change.id)
        changes.append(moved)
        newIDs[change.id] = moved.id
    }

    /// Back under App Information, on its own.
    private static func untied(_ change: PendingChange, versionString: String) -> PendingChange {
        var change = change
        change.section = .appInformation
        change.dependsOn = nil
        change.creation = nil
        if change.blockedReason == StoreVersionDraftRules.lockedReason(versionString) { change.blockedReason = nil }
        let builder = AppInformationChangeBuilder(appID: change.appID, ids: AppInformationResourceIDs(appID: change.appID, appInfoID: ""))
        if let page = builder.page(of: change) { change.group = builder.group(page) }
        return change
    }
}
