//
//  ChangeQueue.swift
//  Atlas
//

import Foundation
import Observation

/// Every pending change across all apps, in the order they were made. The
/// sections add to it (Pricing, Store Page, App Information, assistants);
/// the toolbar shows its count and Review & Push sends and removes them.
/// Shared through the SwiftUI environment.
///
/// The next versions started on this Mac (`drafts`) are kept with it, since
/// "Create version 1.4" is in the queue only while something waits for the
/// version (`ChangeQueue+NextVersion.swift`).
@MainActor
@Observable
final class ChangeQueue {
    private(set) var changes: [PendingChange] = []
    /// The next versions App Store Connect doesn't have yet, one per app and
    /// platform.
    private(set) var drafts: [StoreVersionDraft] = []
    /// Set when the saved queue couldn't be read or written.
    private(set) var persistenceError: String?

    /// A push is sending: what waits for a new version stays as it is until
    /// it ends, since the push looks its changes up by id.
    @ObservationIgnored var isPushing = false
    /// Changes that got another id when their version did, old → new, for
    /// what still knows the old one (a push that's tried again). This
    /// launch only.
    @ObservationIgnored private var movedIDs: [PendingChange.ID: PendingChange.ID] = [:]
    private let persistence: (any ChangeQueuePersistence)?
    private let draftPersistence: (any StoreVersionDraftPersistence)?

    init(
        persistence: (any ChangeQueuePersistence)? = nil, drafts draftPersistence: (any StoreVersionDraftPersistence)? = nil,
        changes: [PendingChange] = []
    ) {
        self.persistence = persistence
        self.draftPersistence = draftPersistence
        self.changes = changes
        do {
            if let persistence, changes.isEmpty { self.changes = try persistence.load().map(\.withoutOwnReview) }
            if let draftPersistence { drafts = try draftPersistence.load() }
        } catch {
            persistenceError = error.localizedDescription
        }
        drafts = StoreVersionDraftRules.adopting(self.changes, drafts: drafts)
        self.changes = AppTagQueueRule.settled(StoreVersionDraftRules.settled(self.changes, drafts: drafts))
    }

    // MARK: - Reading

    func change(id: PendingChange.ID) -> PendingChange? {
        changes.first { $0.id == id }
    }

    /// The id `id`'s change has now: another one once its version got its
    /// number changed, or became App Store Connect's.
    func currentID(of id: PendingChange.ID) -> PendingChange.ID {
        var current = id
        // Each move is recorded once, so this ends.
        while let next = movedIDs[current], next != current { current = next }
        return current
    }

    func changes(for appID: StoreApp.ID) -> [PendingChange] {
        changes.filter { $0.appID == appID }
    }

    func changes(for appID: StoreApp.ID, section: AppWorkspaceSection) -> [PendingChange] {
        changes.filter { $0.appID == appID && $0.section == section }
    }

    func hasChanges(for appID: StoreApp.ID) -> Bool {
        changes.contains { $0.appID == appID }
    }

    // MARK: - Changing

    /// Adds a change, or replaces the one with the same id in place. When the
    /// person and an assistant both edit the same field to different values,
    /// both versions are kept and the review sheet asks which to push.
    func upsert(_ change: PendingChange) {
        upsert(contentsOf: [change])
    }

    func upsert(contentsOf newChanges: [PendingChange]) {
        guard !newChanges.isEmpty else { return }
        var orphaned: Set<PendingChange.ID> = []
        for change in newChanges {
            if let requested = StoreVersionDraft(requestedBy: change) {
                queueCreation(change, of: requested)
                continue
            }
            startDraftIfNeeded(for: change)
            if let index = changes.firstIndex(where: { $0.id == change.id }) {
                // What depends on it was made for how it was. A new
                // subscription's offers stay with it
                // (`keepsDependentsWhenEdited`).
                if changes[index].requests != change.requests, !change.keepsDependentsWhenEdited {
                    orphaned.formUnion(dependents(of: [change.id]))
                }
                changes[index] = Self.merge(changes[index], with: change)
            } else {
                changes.append(change)
            }
        }
        orphaned.subtract(newChanges.map(\.id))
        changes.removeAll { orphaned.contains($0.id) }
        save()
    }

    /// The change to keep when `new` arrives for the same target as
    /// `existing`: the person's version stays primary and an assistant's
    /// different version becomes the alternative.
    private static func merge(_ existing: PendingChange, with new: PendingChange) -> PendingChange {
        let existingIsAssistant = existing.source.isAssistant
        let newIsAssistant = new.source.isAssistant
        guard existingIsAssistant != newIsAssistant, existing.newValue != new.newValue else {
            var replaced = new
            if replaced.alternative == nil, let alternative = existing.alternative, alternative.source.isAssistant != newIsAssistant {
                replaced.alternative = alternative
            }
            return replaced
        }
        var person = newIsAssistant ? existing : new
        let assistant = newIsAssistant ? new : existing
        person.alternative = ChangeAlternative(
            newValue: assistant.newValue,
            source: assistant.source,
            requests: assistant.requests,
            restoreRequests: assistant.restoreRequests,
            note: assistant.groupNote,
            blockedReason: assistant.blockedReason,
            layers: assistant.layers
        )
        return person
    }

    func discard(id: PendingChange.ID) {
        discard(ids: [id])
    }

    /// Removes the changes, and every change that depends on them: a new
    /// version's texts go with it. Discarding "Create version 1.4" itself
    /// gives the version up; discarding its last text only empties it.
    func discard(ids: some Sequence<PendingChange.ID>) {
        let ids = Set(ids)
        guard changes.contains(where: { ids.contains($0.id) }) else { return }
        let gone = ids.union(dependents(of: ids))
        drafts.removeAll { ids.contains($0.changeID) }
        changes.removeAll { gone.contains($0.id) }
        save()
    }

    /// Removes a change App Store Connect took. What depends on it stays:
    /// a new version's texts that failed go out again on the next push.
    func remove(pushed id: PendingChange.ID) {
        guard let pushed = change(id: id) else { return }
        for index in drafts.indices where drafts[index].changeID == id {
            drafts[index].isCreated = true
        }
        changes.removeAll { $0.id == id }
        AppTagQueueRule.noting(pushed: pushed, in: &changes)
        save()
    }

    /// Discards every change matching `predicate`, e.g. all of one app's, or
    /// "Reject All" from one assistant, with what depends on them.
    func discardAll(where predicate: (PendingChange) -> Bool) {
        discard(ids: changes.filter(predicate).map(\.id))
    }

    /// The changes that depend on `ids`, directly or through another one.
    func dependents(of ids: some Sequence<PendingChange.ID>) -> Set<PendingChange.ID> {
        var found: Set<PendingChange.ID> = []
        var next = Set(ids)
        while !next.isEmpty {
            let more = changes.filter { change in
                change.dependsOn.map(next.contains) == true && !found.contains(change.id)
            }.map(\.id)
            found.formUnion(more)
            next = Set(more)
        }
        return found
    }

    /// Every proposal from one assistant ("Reject All from Claude Code"):
    /// its changes go, and its versions of fields the person also edited. A
    /// new version it asked for goes too, unless someone else wrote for it:
    /// then it stays, for what they wrote.
    func rejectAll(fromAssistant client: String) {
        let source = ChangeSource.assistant(client: client)
        let rejected = Set(changes.filter { $0.source == source }.map(\.id))
        let kept = Set(changes.filter { $0.source != source }.compactMap(\.dependsOn)).intersection(drafts.map(\.changeID))
        let gone = rejected.subtracting(kept)
        let dependents = dependents(of: gone)
        drafts = drafts.compactMap { draft in
            guard rejected.contains(draft.changeID) else { return draft }
            return kept.contains(draft.changeID) ? draft.withoutRequest : nil
        }
        // The creation of one that stays comes back as nobody's request.
        changes.removeAll { rejected.contains($0.id) || dependents.contains($0.id) }
        for index in changes.indices where changes[index].alternative?.source == source {
            changes[index].alternative = nil
        }
        save()
    }

    /// The person looked at an assistant's proposal and keeps it: it can
    /// be pushed now.
    func accept(id: PendingChange.ID) {
        accept(ids: [id])
    }

    func accept(ids: some Sequence<PendingChange.ID>) {
        let ids = Set(ids)
        guard changes.contains(where: { ids.contains($0.id) && $0.awaitingAcceptance != nil }) else { return }
        for index in changes.indices where ids.contains(changes[index].id) {
            changes[index].awaitingAcceptance = nil
        }
        save()
    }

    /// Puts an assistant's details, how sure and gloss on the changes it
    /// queued, after the section’s builder made them: on the change
    /// when it's the assistant's, or on its alternative when the person's
    /// version of the field stays primary. Nil `layers` leaves them as
    /// they are.
    func attach(_ layers: SuggestionLayers?, to ids: some Sequence<PendingChange.ID>) {
        guard let layers else { return }
        let ids = Set(ids)
        var changed = false
        for index in changes.indices where ids.contains(changes[index].id) {
            if changes[index].source.isAssistant {
                changes[index].layers = layers
                changed = true
            } else if changes[index].alternative?.source.isAssistant == true {
                changes[index].alternative?.layers = layers
                changed = true
            }
        }
        if changed { save() }
    }

    func attach(_ layers: SuggestionLayers?, to id: PendingChange.ID) {
        attach(layers, to: [id])
    }

    // MARK: - Conflicts

    /// Records that App Store Connect has a different value now; the change
    /// is skipped until it's resolved.
    func markRemoteConflict(id: PendingChange.ID, _ conflict: RemoteConflict) {
        update(id) { $0.remoteConflict = conflict }
    }

    /// "Keep mine": push this value anyway, over App Store Connect's.
    func keepMine(id: PendingChange.ID) {
        update(id) { change in
            guard let conflict = change.remoteConflict else { return }
            change.conflictCheck?.expected = conflict.remoteRawValue
            change.oldValue = conflict.remoteDisplayValue
            change.remoteConflict = nil
        }
    }

    /// "Use App Store Connect's": the change is dropped.
    func useRemote(id: PendingChange.ID) {
        discard(id: id)
    }

    /// Picks the person's version or the assistant's of a field both
    /// edited. The assistant's takes its reason and its block along.
    func resolveAlternative(id: PendingChange.ID, keepAlternative: Bool) {
        update(id) { change in
            guard let alternative = change.alternative else { return }
            if keepAlternative {
                change.newValue = alternative.newValue
                change.source = alternative.source
                change.requests = alternative.requests
                change.restoreRequests = alternative.restoreRequests
                change.blockedReason = alternative.blockedReason
                if let note = alternative.note { change.groupNote = note }
                change.layers = alternative.layers
            }
            change.alternative = nil
        }
    }

    /// An assistant's version of a change the person queued, kept beside
    /// it as the alternative (replacing an older one); the person's stays
    /// what's pushed until they pick. Nil `alternative` takes it back.
    func setAlternative(_ alternative: ChangeAlternative?, id: PendingChange.ID) {
        update(id) { $0.alternative = alternative }
    }

    // MARK: - Options

    /// Flips a change's option (e.g. "Publish to the App Store") in review.
    /// An option that can't be turned on stays off.
    func setOption(id: PendingChange.ID, isOn: Bool) {
        update(id) { change in
            guard var option = change.option, option.isEnabled || !isOn else { return }
            option.isOn = isOn
            change.option = option
        }
    }

    private func update(_ id: PendingChange.ID, _ body: (inout PendingChange) -> Void) {
        guard let index = changes.firstIndex(where: { $0.id == id }) else { return }
        body(&changes[index])
        save()
    }

    // MARK: - Next versions

    /// Changes the drafts and what's queued for them together, as one step
    /// (`ChangeQueue+NextVersion.swift`). `moved` maps the ids that changed.
    func updateDrafts(
        moved: [PendingChange.ID: PendingChange.ID] = [:], _ body: (inout [StoreVersionDraft], inout [PendingChange]) -> Void
    ) {
        var newDrafts = drafts
        var newChanges = changes
        body(&newDrafts, &newChanges)
        newChanges = StoreVersionDraftRules.settled(newChanges, drafts: newDrafts)
        guard newDrafts != drafts || newChanges != changes else { return }
        for (old, new) in moved where old != new {
            movedIDs[old] = new
            // Back at an id it had before: that one is current again.
            movedIDs[new] = nil
        }
        drafts = newDrafts
        changes = newChanges
        save()
    }

    /// "Create version 1.4", asked for by name: it stays until it's pushed
    /// or discarded, and another number takes along what was written for
    /// the one before. One put back with its texts comes and goes with them
    /// again, and never replaces one that was asked for since.
    private func queueCreation(_ change: PendingChange, of requested: StoreVersionDraft) {
        if !requested.isRequested, draft(for: requested.appID, platform: requested.platform) != nil { return }
        renumberDraft(for: requested.appID, platform: requested.platform, to: requested.version.versionString)
        if let index = drafts.firstIndex(where: { $0.isFor(requested.appID, platform: requested.platform) }) {
            drafts[index] = requested
        } else {
            drafts.append(requested)
        }
        if let index = changes.firstIndex(where: { $0.id == change.id }) {
            changes[index] = change
        } else {
            changes.append(change)
        }
    }

    /// A change written for a version nobody started yet starts it.
    private func startDraftIfNeeded(for change: PendingChange) {
        guard let draft = StoreVersionDraftRules.draft(startedBy: change), self.draft(for: draft.appID, platform: draft.platform) == nil else { return }
        drafts.append(draft)
    }

    private func save() {
        let settled = AppTagQueueRule.settled(StoreVersionDraftRules.settled(changes, drafts: drafts))
        if settled != changes { changes = settled }
        do {
            try draftPersistence?.save(drafts)
            try persistence?.save(changes)
            persistenceError = nil
        } catch {
            persistenceError = error.localizedDescription
        }
    }
}
