//
//  DraftSubmissionCenter.swift
//  Atlas
//

import Foundation
import Observation

/// Review & Push's check of what's in a draft submission: those changes
/// wait, with the reason on their row, and one button takes what they
/// belong to out of the draft. Nothing is deleted: it can be added again
/// when the person submits.
@MainActor
@Observable
final class DraftSubmissionCenter {
    /// What's in a draft, by what the changes write into.
    private(set) var found: [DraftSubmissionOwner: DraftSubmissionItem] = [:]
    /// Items being taken out now.
    private(set) var takingOut: Set<DraftSubmissionItem.ID> = []
    /// Why the last one couldn't be taken out, and which.
    private(set) var problem: DraftSubmissionProblem?

    let queue: ChangeQueue
    private let transport: @MainActor () -> (any PushTransport)?

    init(queue: ChangeQueue, transport: @escaping @MainActor () -> (any PushTransport)?) {
        self.queue = queue
        self.transport = transport
    }

    // MARK: - Reading

    /// The items that keep `changes` from going, each once.
    func items(for changes: [PendingChange]) -> [DraftSubmissionItem] {
        var seen: Set<DraftSubmissionItem.ID> = []
        return changes.compactMap { change in
            guard let item = DraftSubmissionOwner(change).flatMap({ found[$0] }), seen.insert(item.id).inserted else { return nil }
            return item
        }
    }

    /// The App Store version's own item, for its screenshots.
    func item(forVersion id: String?) -> DraftSubmissionItem? {
        id.flatMap { found[.version($0)] }
    }

    func isTakingOut(_ items: [DraftSubmissionItem]) -> Bool {
        items.contains { takingOut.contains($0.id) }
    }

    func problem(with items: [DraftSubmissionItem]) -> String? {
        guard let problem, items.contains(where: { $0.id == problem.itemID }) else { return nil }
        return problem.text
    }

    // MARK: - Checking

    /// What to look for: every queued change of `apps`, and the versions
    /// whose screenshots wait.
    static func owners(of changes: [PendingChange], versions: [String]) -> Set<DraftSubmissionOwner> {
        Set(changes.compactMap(DraftSubmissionOwner.init)).union(versions.map(DraftSubmissionOwner.version))
    }

    /// Looks for one app's changes in its draft submissions. When it can't
    /// be read, what's known stays: a push then says what Apple says.
    func check(appID: StoreApp.ID, versions: [String] = []) async {
        guard let transport = transport() else { return }
        let owners = Self.owners(of: queue.changes(for: appID), versions: versions)
        guard let reading = try? await DraftSubmissionReader(transport: transport).drafts(of: owners, appID: appID), !Task.isCancelled else { return }
        for owner in reading.read { found[owner] = reading.found[owner] }
        settle(appID: appID, except: owners.subtracting(reading.read))
    }

    /// Blocks what's in a draft and frees what's out of it. A push looks
    /// its changes up by id, so nothing moves while one runs.
    private func settle(appID: StoreApp.ID, except unread: Set<DraftSubmissionOwner> = []) {
        guard !queue.isPushing else { return }
        let found = found
        queue.updateDrafts { _, changes in
            changes = changes.map { change in
                let isUnread = DraftSubmissionOwner(change).map(unread.contains) ?? false
                return change.appID == appID && !isUnread ? Self.settled(change, found: found) : change
            }
        }
    }

    /// Its own problem, like too many screenshots, comes first.
    nonisolated static func settled(_ change: PendingChange, found: [DraftSubmissionOwner: DraftSubmissionItem]) -> PendingChange {
        var settled = change
        let isInDraft = DraftSubmissionOwner(change).map { found[$0] != nil } ?? false
        if isInDraft {
            settled.blockedReason = change.blockedReason ?? reason
        } else if change.blockedReason == reason {
            settled.blockedReason = nil
        }
        return settled
    }

    nonisolated static var reason: String {
        String(
            localized: "It’s in a draft submission. Take it out to push this.",
            comment: "kind:error · Review & Push row of a change Apple refuses while what it belongs to waits in a draft submission"
        )
    }

    // MARK: - Taking out

    /// Takes `items` out of the draft; true when all of them are, so what
    /// they belong to is read again.
    func takeOut(_ items: [DraftSubmissionItem], appID: StoreApp.ID) async -> Bool {
        guard let transport = transport(), !items.isEmpty, !isTakingOut(items) else { return false }
        problem = nil
        let ids = Set(items.map(\.id))
        takingOut.formUnion(ids)
        defer { takingOut.subtract(ids) }
        let reader = DraftSubmissionReader(transport: transport)
        for item in items {
            do {
                try await reader.takeOut(item)
            } catch {
                problem = DraftSubmissionProblem(itemID: item.id, error: error)
                return false
            }
            found = found.filter { $0.value != item }
            settle(appID: appID)
        }
        return true
    }
}
