//
//  LicenseAgreementPushTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Going back to Apple's license agreement on its way to App Store Connect:
/// the agreement the app has then is the one deleted, and none there counts
/// as done.
@MainActor
@Suite("License agreement · push")
struct LicenseAgreementPushTests {
    private let removal = LicenseAgreementRemoval(appID: "0450000001")
    private let path = "/v1/apps/0450000001/endUserLicenseAgreement"

    private func push(_ change: PendingChange, transport: any PushTransport) async -> ChangeQueue {
        let queue = ChangeQueue()
        queue.upsert(change)
        let controller = PushController(queue: queue, history: PushHistory(), transport: transport)
        controller.push([change])
        await controller.waitUntilFinished()
        return queue
    }

    @Test func theQueuedRequestIsReadBack() {
        #expect(LicenseAgreementRemoval(removal.request) == removal)
        #expect(LicenseAgreementRemoval(PushRequest(method: .delete, path: "/v1/endUserLicenseAgreements/e1", body: nil)) == nil)
        #expect(LicenseAgreementRemoval(PushRequest(method: .patch, path: path, body: nil)) == nil)
    }

    @Test func theAgreementThereThenIsDeleted() async throws {
        let transport = FakePushTransport(remote: [path: Data(#"{"data":{"type":"endUserLicenseAgreements","id":"eula-7"}}"#.utf8)])
        try await removal.send(via: transport)
        #expect(transport.sent.map(\.path) == ["/v1/endUserLicenseAgreements/eula-7"])
        #expect(transport.sent.map(\.method) == [.delete])
    }

    @Test func noneThereIsDone() async throws {
        let empty = FakePushTransport(remote: [path: Data(#"{"data":null}"#.utf8)])
        try await removal.send(via: empty)
        #expect(empty.sent.isEmpty)
        try await removal.send(via: MissingResourceTransport())
    }

    /// The push reads first that nobody changed the agreement: a 404 is an
    /// app that still has none.
    @Test func yourOwnIsPushedOverNone() async throws {
        let builder = AppInformationTestSupport.builder
        let change = try #require(builder.licenseAgreementChange(
            from: .standard, to: CustomLicenseAgreement(text: "Our terms.", territoryIDs: ["USA"]), everywhere: 175
        ))
        let transport = MissingResourceTransport()
        let queue = await push(change, transport: transport)
        #expect(queue.changes.isEmpty)
        #expect(transport.sent.map(\.path) == ["/v1/endUserLicenseAgreements"])
    }

    /// Changes saved before have no `missingIsEmpty`.
    @Test func changesSavedBeforeStillRead() throws {
        let plain = ConflictCheck(path: "/v1/apps/1", keyPath: ["data"], expected: "a")
        let saved = try JSONEncoder().encode(plain)
        #expect(String(bytes: saved, encoding: .utf8)?.contains("missingIsEmpty") == false)
        #expect(try JSONDecoder().decode(ConflictCheck.self, from: saved) == plain)
    }
}
