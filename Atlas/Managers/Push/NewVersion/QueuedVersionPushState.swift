//
//  QueuedVersionPushState.swift
//  Atlas
//

import Foundation

/// Fills in a new version's placeholders (`QueuedVersionPlaceholder`) in
/// its texts' requests: the version this push created, or the one App Store
/// Connect already had (`AppStoreVersionLookup`); its localizations, which
/// App Store Connect copied from the version before; its App Review
/// details, made with the first one's fields when it has none; and the app
/// info being prepared with it (name, subtitle, privacy URLs, categories,
/// age rating), its localizations and age rating declaration. Each is read
/// once per push, and again after a pause while a version this push just
/// made doesn't have it yet (`pacing`).
@MainActor
final class QueuedVersionPushState {
    /// Where the version stands in this push.
    enum Made: Equatable {
        /// Created, or found there: its ID.
        case made(String)
        /// In this push and not created (it failed, or wasn't sent).
        case notMade
        /// Not in this push: an earlier one may have created it.
        case notInPush
    }

    /// How long it waits for what App Store Connect makes with a version
    /// (tests: `.immediate`).
    var pacing = QueuedVersionPacing.standard

    /// The versions this push made itself.
    private var newVersions: Set<String> = []
    /// Each version's ID, by `appID|platform|versionString`.
    private var versionIDs: [String: String] = [:]
    /// Each version's localizations, by locale code.
    private var localizations: [String: [String: String]] = [:]
    /// Each version's App Review details, once read or made; nil when it
    /// has none.
    private var reviewDetails: [String: String?] = [:]
    /// The app info being prepared, by app.
    private var appInfos: [StoreApp.ID: String] = [:]
    /// Each app info's localizations, by locale code.
    private var appInfoLocalizations: [String: [String: String]] = [:]
    /// Each app info's age rating declaration.
    private var ageRatings: [String: String] = [:]

    /// Reads in flight or made this push, by path and which look it is:
    /// texts going side by side share one read of their version's
    /// localizations.
    private var fetches: [String: Task<AppStoreConnectResponse, any Error>] = [:]

    func reset() {
        fetches = [:]
        newVersions = []
        versionIDs = [:]
        localizations = [:]
        reviewDetails = [:]
        appInfos = [:]
        appInfoLocalizations = [:]
        ageRatings = [:]
    }

    /// `request` with every placeholder filled in. For the first App Review
    /// field of a version without App Review details, a `POST` that makes
    /// them, and the version's ID: pass the ID App Store Connect gave them
    /// to `noteReviewDetail` so the next fields write into them.
    func resolving(
        _ request: PushRequest,
        appID: StoreApp.ID,
        made: (QueuedVersionPlaceholder) -> Made,
        transport: any PushTransport,
        note: (AppStoreConnectRateLimit?) -> Void
    ) async throws -> (request: PushRequest, makesReviewDetailFor: String?) {
        var request = request
        while let placeholder = QueuedVersionPlaceholder.all(in: request).first {
            let versionID = try await versionID(of: placeholder, appID: appID, made: made(placeholder), transport: transport, note: note)
            switch placeholder.kind {
            case .version:
                request = request.replacing(placeholder.token, with: versionID)
            case let .localization(locale):
                let id = try await localizationID(locale, versionID: versionID, placeholder: placeholder, transport: transport, note: note)
                request = request.replacing(placeholder.token, with: id)
            case .appInfo, .appInfoLocalization, .ageRating:
                let id = try await appInfoResourceID(placeholder, appID: appID, versionID: versionID, transport: transport, note: note)
                request = request.replacing(placeholder.token, with: id)
            case .reviewDetail:
                if let id = try await reviewDetailID(versionID: versionID, transport: transport, note: note) {
                    request = request.replacing(placeholder.token, with: id)
                } else {
                    return (Self.reviewDetailCreate(from: request, versionID: versionID), versionID)
                }
            }
        }
        return (request, nil)
    }

    /// `path`, read once per push and look however many texts ask at the
    /// same time.
    private func fetch(_ path: String, look: Int = 0, transport: any PushTransport) async throws -> AppStoreConnectResponse {
        let key = "\(look) \(path)"
        if let task = fetches[key] { return try await task.value }
        let task = Task { try await transport.fetch(path) }
        fetches[key] = task
        do {
            return try await task.value
        } catch {
            fetches[key] = nil
            throw error
        }
    }

    /// Reads until `read` finds what it's after: with pauses in a version
    /// this push made, since App Store Connect may still be filling it in,
    /// and once in any other.
    private func reading<Value>(in versionID: String, _ read: @MainActor (Int) async throws -> Value?) async throws -> Value? {
        guard isNew(versionID) else { return try await read(0) }
        return try await pacing.first(read)
    }

    /// Images that wait for a version to be made or not
    /// (`PushController.versionForImages`).
    private var waiting: [CheckedContinuation<Void, Never>] = []

    /// Until something of the push ended.
    func waitForProgress() async {
        await withCheckedContinuation { waiting.append($0) }
    }

    /// A change ended, or the push did: who waits looks again.
    func wakeWaiting() {
        let ready = waiting
        waiting = []
        for continuation in ready { continuation.resume() }
    }

    /// The version this push made with its own `POST`.
    func noteNew(_ versionID: String) {
        newVersions.insert(versionID)
    }

    /// Whether this push made the version: it holds nothing but what App
    /// Store Connect copied from the one before.
    func isNew(_ versionID: String) -> Bool {
        newVersions.contains(versionID)
    }

    /// Whether this push made any version: App Store Connect may still be
    /// copying things into it.
    var madeOne: Bool { !newVersions.isEmpty }

    /// The path of a conflict check with its placeholders filled in; nil
    /// when there's nothing to check: this push made the version, or it has
    /// no App Review details yet.
    func checkPath(
        _ path: String,
        appID: StoreApp.ID,
        made: (QueuedVersionPlaceholder) -> Made,
        transport: any PushTransport,
        note: (AppStoreConnectRateLimit?) -> Void
    ) async throws -> String? {
        guard let placeholder = QueuedVersionPlaceholder.all(in: path).first else { return path }
        let versionID = try await versionID(of: placeholder, appID: appID, made: made(placeholder), transport: transport, note: note)
        guard !isNew(versionID) else { return nil }
        let request = PushRequest(method: .patch, path: path)
        let resolved = try await resolving(request, appID: appID, made: made, transport: transport, note: note)
        return resolved.makesReviewDetailFor == nil ? resolved.request.path : nil
    }

    /// The App Review details a `POST` from `resolving` made.
    func noteReviewDetail(_ id: String, versionID: String) {
        reviewDetails[versionID] = id
    }

    // MARK: - The version

    private func versionID(
        of placeholder: QueuedVersionPlaceholder,
        appID: StoreApp.ID,
        made: Made,
        transport: any PushTransport,
        note: (AppStoreConnectRateLimit?) -> Void
    ) async throws -> String {
        let key = "\(appID)|\(placeholder.platform)|\(placeholder.versionString)"
        if let known = versionIDs[key] { return known }
        let id: String
        switch made {
        case let .made(made):
            id = made
        case .notMade:
            throw QueuedVersionPlaceholder.CreationFailed(versionString: placeholder.versionString)
        case .notInPush:
            let version = NewAppVersion(versionString: placeholder.versionString, platform: placeholder.platform)
            let found = try await AppStoreVersionLookup(appID: appID, version: version).find { path in
                let response = try await fetch(path, transport: transport)
                note(response.rateLimit)
                return response.data
            }
            guard let found else { throw QueuedVersionPlaceholder.NotCreated(versionString: placeholder.versionString) }
            id = found.id
        }
        versionIDs[key] = id
        return id
    }

    // MARK: - Its localizations

    private func localizationID(
        _ locale: String,
        versionID: String,
        placeholder: QueuedVersionPlaceholder,
        transport: any PushTransport,
        note: (AppStoreConnectRateLimit?) -> Void
    ) async throws -> String {
        if let known = localizations[versionID]?[locale] { return known }
        let path = "/v1/appStoreVersions/\(versionID)/appStoreVersionLocalizations?fields%5BappStoreVersionLocalizations%5D=locale&limit=50"
        let id = try await reading(in: versionID) { look in
            let ids = try await localeIDs(from: path, look: look, transport: transport, note: note)
            localizations[versionID] = ids
            return ids[locale]
        }
        guard let id else {
            throw QueuedVersionPlaceholder.MissingLocalization(locale: locale, versionString: placeholder.versionString)
        }
        return id
    }

    /// Every resource's ID by its `locale`, following pages from `path`.
    private func localeIDs(
        from path: String,
        look: Int,
        transport: any PushTransport,
        note: (AppStoreConnectRateLimit?) -> Void
    ) async throws -> [String: String] {
        var next: String? = path
        var ids: [String: String] = [:]
        while let page = next {
            let response = try await fetch(page, look: look, transport: transport)
            note(response.rateLimit)
            let object = try? JSONSerialization.jsonObject(with: response.data) as? [String: Any]
            for resource in object?["data"] as? [[String: Any]] ?? [] {
                guard let id = resource["id"] as? String,
                      let locale = (resource["attributes"] as? [String: Any])?["locale"] as? String
                else { continue }
                ids[locale] = id
            }
            next = (object?["links"] as? [String: Any])?["next"] as? String
        }
        return ids
    }

    // MARK: - Its app info

    /// The app info being prepared with the version (made with it, or
    /// already there for another platform's), or its localization or age
    /// rating declaration. Never the live one: nothing of it can change.
    private func appInfoResourceID(
        _ placeholder: QueuedVersionPlaceholder,
        appID: StoreApp.ID,
        versionID: String,
        transport: any PushTransport,
        note: (AppStoreConnectRateLimit?) -> Void
    ) async throws -> String {
        let infoID = try await appInfoID(appID: appID, versionID: versionID, placeholder: placeholder, transport: transport, note: note)
        switch placeholder.kind {
        case let .appInfoLocalization(locale):
            if let known = appInfoLocalizations[infoID]?[locale] { return known }
            let path = "/v1/appInfos/\(infoID)/appInfoLocalizations?fields%5BappInfoLocalizations%5D=locale&limit=50"
            let id = try await reading(in: versionID) { look in
                let ids = try await localeIDs(from: path, look: look, transport: transport, note: note)
                appInfoLocalizations[infoID] = ids
                return ids[locale]
            }
            guard let id else {
                throw QueuedVersionPlaceholder.MissingLocalization(locale: locale, versionString: placeholder.versionString)
            }
            return id
        case .ageRating:
            if let known = ageRatings[infoID] { return known }
            let response = try await fetch("/v1/appInfos/\(infoID)/ageRatingDeclaration", transport: transport)
            note(response.rateLimit)
            let object = try? JSONSerialization.jsonObject(with: response.data) as? [String: Any]
            guard let id = (object?["data"] as? [String: Any])?["id"] as? String else {
                throw QueuedVersionPlaceholder.NoAppInfo(versionString: placeholder.versionString)
            }
            ageRatings[infoID] = id
            return id
        default:
            return infoID
        }
    }

    private func appInfoID(
        appID: StoreApp.ID,
        versionID: String,
        placeholder: QueuedVersionPlaceholder,
        transport: any PushTransport,
        note: (AppStoreConnectRateLimit?) -> Void
    ) async throws -> String {
        if let known = appInfos[appID] { return known }
        let id = try await reading(in: versionID) { look in
            let response = try await fetch("/v1/apps/\(appID)/appInfos?fields%5BappInfos%5D=state&limit=50", look: look, transport: transport)
            note(response.rateLimit)
            let object = try? JSONSerialization.jsonObject(with: response.data) as? [String: Any]
            let infos = (object?["data"] as? [[String: Any]] ?? []).compactMap { resource -> (id: String, state: AppInfoState)? in
                guard let id = resource["id"] as? String else { return nil }
                return (id, AppInfoState(apiValue: (resource["attributes"] as? [String: Any])?["state"] as? String))
            }
            if let prepared = infos.first(where: \.state.isEditable) { return prepared.id }
            // Another platform's version took it to Apple.
            if infos.contains(where: { !$0.state.isFinished }) { throw QueuedVersionPlaceholder.AppInfoWithApple() }
            return nil
        }
        guard let id else { throw QueuedVersionPlaceholder.NoAppInfo(versionString: placeholder.versionString) }
        appInfos[appID] = id
        return id
    }

    // MARK: - Its App Review details

    private func reviewDetailID(
        versionID: String,
        transport: any PushTransport,
        note: (AppStoreConnectRateLimit?) -> Void
    ) async throws -> String? {
        if let known = reviewDetails[versionID] { return known }
        let id: String?
        do {
            let response = try await fetch("/v1/appStoreVersions/\(versionID)/appStoreReviewDetail", transport: transport)
            note(response.rateLimit)
            let object = try? JSONSerialization.jsonObject(with: response.data) as? [String: Any]
            id = (object?["data"] as? [String: Any])?["id"] as? String
        } catch AppStoreConnectError.notFound {
            id = nil
        }
        reviewDetails[versionID] = id
        return id
    }

    /// The version has no App Review details: a `POST` that makes them with
    /// `request`'s fields.
    static func reviewDetailCreate(from request: PushRequest, versionID: String) -> PushRequest {
        let object = request.body.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }
        let attributes = (object?["data"] as? [String: Any])?["attributes"] as? [String: Any] ?? [:]
        let body: [String: Any] = [
            "data": [
                "type": "appStoreReviewDetails",
                "attributes": attributes,
                "relationships": ["appStoreVersion": ["data": ["type": "appStoreVersions", "id": versionID]]],
            ],
        ]
        let data = (try? JSONSerialization.data(withJSONObject: body, options: [.sortedKeys, .withoutEscapingSlashes])) ?? Data()
        return PushRequest(method: .post, path: "/v1/appStoreReviewDetails", body: data)
    }
}
