//
//  AppStoreVersionLookup.swift
//  Atlas
//

import Foundation

/// Finds the version a next version's changes go into when App Store
/// Connect has one already: made by a push that stopped after it, or by
/// someone else since Atlas read the app's versions. The one with its
/// number comes first; without it, the one being prepared on that platform,
/// whatever its number, since there's only ever one.
///
/// A version that's out or with Apple is never written to: finding one
/// says so instead (`AppStoreVersionTaken`).
struct AppStoreVersionLookup: Hashable, Sendable {
    /// App Store Connect's version.
    struct Found: Hashable, Sendable {
        var id: String
        var versionString: String
    }

    var appID: String
    var version: NewAppVersion

    /// `GET` the app's versions with that number on that platform.
    var numberPath: String {
        let number = version.versionString.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? version.versionString
        return path(filter: "filter%5BversionString%5D=\(number)")
    }

    /// `GET` the platform's version that isn't out yet.
    var preparedPath: String {
        path(filter: "filter%5BappVersionState%5D=\(Self.notOutStates.joined(separator: ","))")
    }

    /// Every state between being made and being out (`AppVersionState`).
    private static let notOutStates = [
        "PREPARE_FOR_SUBMISSION", "READY_FOR_REVIEW", "DEVELOPER_REJECTED", "REJECTED", "METADATA_REJECTED", "INVALID_BINARY",
        "WAITING_FOR_EXPORT_COMPLIANCE", "WAITING_FOR_REVIEW", "IN_REVIEW", "ACCEPTED", "PENDING_DEVELOPER_RELEASE", "PENDING_APPLE_RELEASE",
        "PROCESSING_FOR_DISTRIBUTION",
    ]

    private func path(filter: String) -> String {
        "/v1/apps/\(appID)/appStoreVersions?\(filter)&filter%5Bplatform%5D=\(version.platform)"
            + "&fields%5BappStoreVersions%5D=versionString,platform,appVersionState&limit=200"
    }

    /// The version to write into, or nil when App Store Connect has none.
    /// Throws `AppStoreVersionTaken` when the one it has can't change.
    @MainActor
    func find(_ fetch: @MainActor (String) async throws -> Data) async throws -> Found? {
        let named = try await Self.versions(in: fetch(numberPath)).first { $0.number == version.versionString && isOnPlatform($0) }
        if let named { return try writable(named) }
        let prepared = try await Self.versions(in: fetch(preparedPath)).first { listed in
            isOnPlatform(listed) && ListingVersionState(listed: listed.state).map { !$0.isLive } ?? false
        }
        return try prepared.flatMap(writable)
    }

    private func isOnPlatform(_ listed: Listed) -> Bool {
        listed.platform.map { $0 == version.platform } ?? true
    }

    private func writable(_ listed: Listed) throws -> Found? {
        guard listed.state != nil else { return nil }
        guard let state = ListingVersionState(listed: listed.state), !state.isLive else { throw AppStoreVersionTaken.out(listed.number) }
        guard state.isEditable else { throw AppStoreVersionTaken.withApple(listed.number) }
        return Found(id: listed.id, versionString: listed.number)
    }

    // MARK: - Reading

    private struct Listed {
        var id: String
        var number: String
        var platform: String?
        var state: String?
    }

    private static func versions(in data: Data) -> [Listed] {
        let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        return (object?["data"] as? [[String: Any]] ?? []).compactMap { resource in
            guard let id = resource["id"] as? String, let attributes = resource["attributes"] as? [String: Any],
                  let number = attributes["versionString"] as? String
            else { return nil }
            return Listed(id: id, number: number, platform: attributes["platform"] as? String, state: attributes["appVersionState"] as? String)
        }
    }
}
