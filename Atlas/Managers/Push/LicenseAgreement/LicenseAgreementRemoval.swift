//
//  LicenseAgreementRemoval.swift
//  Atlas
//

import Foundation

/// Takes the app's own license agreement away, so Apple's standard one
/// applies again. Its queued request is `DELETE
/// /v1/apps/{id}/endUserLicenseAgreement`, a path Apple only reads: the
/// push reads the agreement the app has then and deletes that one (`DELETE
/// /v1/endUserLicenseAgreements/{id}`), since undoing a new agreement is
/// queued before its ID is known. One that's gone already counts as done.
struct LicenseAgreementRemoval: Hashable, Sendable {
    var appID: StoreApp.ID

    init(appID: StoreApp.ID) {
        self.appID = appID
    }

    /// The step a queued change carries; nil for any other request.
    init?(_ request: PushRequest) {
        let parts = request.path.split(separator: "/")
        guard request.method == .delete, parts.count == 4, parts[0] == "v1", parts[1] == "apps", parts[3] == Self.relationship else { return nil }
        appID = String(parts[2])
    }

    static let relationship = "endUserLicenseAgreement"

    /// Where App Store Connect has the app's own agreement: a 404 without.
    static func path(appID: StoreApp.ID) -> String { "/v1/apps/\(appID)/\(relationship)" }

    /// The queued request.
    var request: PushRequest { PushRequest(method: .delete, path: Self.path(appID: appID), body: nil) }

    @MainActor
    func send(via transport: any PushTransport, note: (AppStoreConnectRateLimit?) -> Void = { _ in }) async throws {
        do {
            let current = try await transport.fetch(Self.path(appID: appID))
            note(current.rateLimit)
            let object = try? JSONSerialization.jsonObject(with: current.data) as? [String: Any]
            guard let id = (object?["data"] as? [String: Any])?["id"] as? String else { return }
            let path = "\(LicenseAgreementWriteDocument.collectionPath)/\(id)"
            try await note(transport.send(PushRequest(method: .delete, path: path, body: nil)).rateLimit)
        } catch AppStoreConnectError.notFound {
            // Gone already: Apple's standard agreement applies.
        }
    }
}
