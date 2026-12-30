//
//  PushController+QueuedVersion.swift
//  Atlas
//

import Foundation

// A new version's texts: their placeholders filled in once the version is
// made, in this push or an earlier one (`QueuedVersionPushState`).
extension PushController {
    /// `request` with its new version's placeholders filled in, and the
    /// version whose App Review details it makes, if it does.
    func resolvingQueuedVersion(
        _ request: PushRequest,
        at index: Int,
        transport: any PushTransport
    ) async throws -> (request: PushRequest, makesReviewDetailFor: String?) {
        let appID = items[index].change.appID
        return try await queuedVersions.resolving(
            request,
            appID: appID,
            made: { queuedVersionMade($0, appID: appID) },
            transport: transport,
            note: { noteRequest($0) }
        )
    }

    /// What checks the item for a conflict now, or nil when there's nothing
    /// to check. A text of a next version names it with placeholders: in a
    /// version this push made there's only what App Store Connect copied;
    /// one that was already there may have texts someone wrote since.
    func conflictCheck(at index: Int, transport: any PushTransport) async throws -> ConflictCheck? {
        let change = items[index].change
        // Queued for a next version before those were checked.
        let unchecked = change.dependsOn == nil ? nil : AppInformationChangeBuilder.versionCheck(of: change)
        guard var check = change.conflictCheck ?? unchecked else { return nil }
        let path = try await queuedVersions.checkPath(
            check.path,
            appID: change.appID,
            made: { queuedVersionMade($0, appID: change.appID) },
            transport: transport,
            note: { noteRequest($0) }
        )
        guard let path else { return nil }
        check.path = path
        return check
    }

    /// `changes` with "Create version 1.4" before what waits for it, when
    /// only some of its texts were picked: they can't go without it.
    func bringingVersions(_ changes: [PendingChange]) -> [PendingChange] {
        var known = Set(changes.map(\.id))
        let missing = changes.compactMap(\.dependsOn).filter { known.insert($0).inserted }.compactMap(queue.change(id:))
        return missing.filter { NewAppVersionChangeBuilder(appID: $0.appID).owns($0) && !$0.isBlocked } + changes
    }

    /// Why `change` isn't sent: the version it's for is in this push and
    /// wasn't created. True of the app's content rights too, which name
    /// nothing of the version but change only with a new one.
    func versionNotMade(for change: PendingChange) -> String? {
        guard let id = change.dependsOn, let item = items.first(where: { $0.id == id }), item.status != .done,
              let version = NewAppVersionChangeBuilder.version(of: item.change), NewAppVersionChangeBuilder(appID: change.appID).owns(item.change)
        else { return nil }
        return QueuedVersionPlaceholder.CreationFailed(versionString: version.versionString).errorDescription
    }

    /// The rows a retry sends again besides the ones that failed: what
    /// wasn't sent because its version, tried again now, wasn't created.
    func waitsForRetriedVersion(_ index: Int) -> Bool {
        guard case .notSent = items[index].status, let version = items[index].change.dependsOn else { return false }
        return items.contains { $0.id == version && ($0.status.isFailure || $0.status == .queued) }
    }

    /// After a `POST` that made a new version's App Review details: the
    /// next fields write into them.
    func noteReviewDetail(madeBy resolved: (request: PushRequest, makesReviewDetailFor: String?), at index: Int) {
        guard let versionID = resolved.makesReviewDetailFor, let id = items[index].createdIDs["appStoreReviewDetails"] else { return }
        queuedVersions.noteReviewDetail(id, versionID: versionID)
    }

    /// A new version's text whose version wasn't created, or a new
    /// subscription's offer whose subscription wasn't, or a tag that has to
    /// stay as it is: it isn't sent, and waits in the queue.
    static func waitingStatus(_ error: any Error) -> PushItemStatus? {
        switch error {
        case let error as AppTagProblem: .notSent(error.text)
        case let error as QueuedSubscriptionPlaceholder.NotCreated: .notSent(error.errorDescription ?? "")
        case let error as NominationPlaceholder.NotCreated: .notSent(error.errorDescription ?? "")
        case let error as QueuedVersionPlaceholder.NotCreated: .notSent(error.errorDescription ?? "")
        case let error as QueuedVersionPlaceholder.CreationFailed: .notSent(error.errorDescription ?? "")
        case let error as QueuedVersionPlaceholder.AppInfoWithApple: .notSent(error.errorDescription ?? "")
        // Nothing the person can fix: it waits until Apple is done.
        case let error as AppStoreVersionTaken where error.isWithApple: .notSent(error.errorDescription ?? "")
        default: nil
        }
    }

    /// A row's outcome for the push's tally.
    static func outcome(_ status: PushItemStatus, stop: String?) -> PushItemOutcome {
        if case let .failed(text) = status { return .failed(text, stop: stop) }
        return stop.map(PushItemOutcome.stopped) ?? .skipped
    }

    /// Where a new version a text waits for stands in this push: made, its
    /// change here and not made (yet), or not here.
    private func queuedVersionMade(_ placeholder: QueuedVersionPlaceholder, appID: StoreApp.ID) -> QueuedVersionPushState.Made {
        let wanted = NewAppVersion(versionString: placeholder.versionString, platform: placeholder.platform)
        let item = items.first { item in
            NewAppVersionChangeBuilder(appID: appID).owns(item.change) && NewAppVersionChangeBuilder.version(of: item.change) == wanted
        }
        guard let item else { return .notInPush }
        if item.status == .done, let id = item.createdIDs["appStoreVersions"] { return .made(id) }
        return .notMade
    }
}
