//
//  NewAppStoreVersionCreate.swift
//  Atlas
//

import Foundation

/// A new version's `POST /v1/appStoreVersions`. App Store Connect refuses
/// it when a push before made the version, or when someone started the next
/// one there: the push then looks for that one (`AppStoreVersionLookup`)
/// and goes on with it instead of failing forever. An answer that never
/// came is looked up once too, since the version may have been made.
struct NewAppStoreVersionCreate: Hashable, Sendable {
    var request: PushRequest
    var appID: String
    var version: NewAppVersion

    init?(_ request: PushRequest) {
        guard request.method == .post, request.path == NewAppVersionChangeBuilder.path, let body = request.body,
              let object = try? JSONSerialization.jsonObject(with: body) as? [String: Any],
              let data = object["data"] as? [String: Any],
              let attributes = data["attributes"] as? [String: Any],
              let versionString = attributes["versionString"] as? String,
              let platform = attributes["platform"] as? String,
              let app = ((data["relationships"] as? [String: Any])?["app"] as? [String: Any])?["data"] as? [String: Any],
              let appID = app["id"] as? String
        else { return nil }
        self.request = request
        self.appID = appID
        version = NewAppVersion(versionString: versionString, platform: platform)
    }

    var lookup: AppStoreVersionLookup { AppStoreVersionLookup(appID: appID, version: version) }

    /// An answer after which the version may be there: 409, 422 or 400
    /// (it's taken), or none at all.
    static func mayBeThere(_ error: any Error) -> Bool {
        if let refusal = error as? AppStoreConnectError, NewSubscriptionCreate.mayBeTaken(refusal) { return true }
        return PushController.mayHaveGoneThrough(error)
    }

    /// Creates the version, or finds the one that's there. `note` gets each
    /// response's rate limit. Throws why it can't be used when App Store
    /// Connect has one that can't change, and its own error when it has
    /// none.
    @MainActor
    func send(via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void) async throws -> MadeAppStoreVersion {
        do {
            let response = try await transport.send(request)
            note(response.rateLimit)
            let object = try? JSONSerialization.jsonObject(with: response.data) as? [String: Any]
            guard let id = (object?["data"] as? [String: Any])?["id"] as? String else { throw AppStoreConnectError.unexpectedPayload }
            return MadeAppStoreVersion(id: id, versionString: version.versionString, isNew: true)
        } catch {
            guard Self.mayBeThere(error) else { throw error }
            let found: AppStoreVersionLookup.Found?
            do {
                found = try await lookup.find { path in
                    let response = try await transport.fetch(path)
                    note(response.rateLimit)
                    return response.data
                }
            } catch let taken as AppStoreVersionTaken {
                throw taken
            } catch _ {
                // Nothing learned: what went wrong first is what to say.
                throw error
            }
            guard let found else { throw error }
            return MadeAppStoreVersion(id: found.id, versionString: found.versionString, isNew: false)
        }
    }
}
