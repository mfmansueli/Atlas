//
//  PushControllerNewVersionTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Pushing "Create version 2.0": created once, found when a push before
/// made it or someone started the next version in App Store Connect, and
/// refused when App Store Connect has one that can't change.
@MainActor
@Suite("Push a new version")
struct PushControllerNewVersionTests {
    private typealias Fixtures = NewVersionPushFixtures

    private let queue = ChangeQueue()

    private func push(via transport: FakePushTransport) async -> PushController {
        queue.upsert(Fixtures.creation)
        return await Fixtures.push(queue, via: transport)
    }

    @Test func theRequestIsReadBack() throws {
        let request = try #require(Fixtures.creation.requests.first)
        let create = try #require(NewAppStoreVersionCreate(request))
        #expect(create.appID == "app1")
        #expect(create.version == Fixtures.version)
        #expect(NewAppStoreVersionCreate(PushRequest(method: .post, path: "/v1/subscriptions", body: request.body)) == nil)
    }

    @Test func theLookupAsksForItsNumberThenForAnythingNotOut() {
        #expect(Fixtures.lookup.numberPath == "/v1/apps/app1/appStoreVersions?filter%5BversionString%5D=2%2E0"
            + "&filter%5Bplatform%5D=IOS&fields%5BappStoreVersions%5D=versionString,platform,appVersionState&limit=200")
        #expect(Fixtures.lookup.preparedPath.contains("filter%5BappVersionState%5D=PREPARE_FOR_SUBMISSION,"))
        #expect(!Fixtures.lookup.preparedPath.contains("READY_FOR_DISTRIBUTION"))
    }

    @Test func aNewVersionIsCreated() async {
        let transport = FakePushTransport(responses: Fixtures.created)
        let controller = await push(via: transport)
        #expect(controller.doneCount == 1)
        #expect(queue.changes.isEmpty)
        #expect(transport.sent.map(\.path) == [Fixtures.createPath])
        #expect(transport.fetched.isEmpty)
        #expect(controller.items.first?.createdID == "ver9")
    }

    @Test func aVersionAPushBeforeCreatedIsFound() async {
        let transport = FakePushTransport(
            createFailures: [Fixtures.createPath: Fixtures.duplicate], remote: [Fixtures.lookup.numberPath: Fixtures.listed()]
        )
        let controller = await push(via: transport)
        #expect(controller.doneCount == 1)
        #expect(transport.fetched == [Fixtures.lookup.numberPath])
        #expect(controller.items.first?.createdID == "ver9")
    }

    @Test func aRefusedNumberTheAppDoesntHaveFails() async throws {
        let transport = FakePushTransport(
            createFailures: [Fixtures.createPath: Fixtures.duplicate],
            remote: [Fixtures.lookup.numberPath: Fixtures.none, Fixtures.lookup.preparedPath: Fixtures.none]
        )
        let controller = await push(via: transport)
        let item = try #require(controller.items.first)
        #expect(item.status.isFailure)
        #expect(queue.change(id: Fixtures.creation.id) != nil)
        #expect(transport.sent.count == 1)
    }

    /// No answer: the version may have been made, so it's looked up once
    /// before anything is called a failure.
    @Test(arguments: [URLError(.timedOut) as any Error, AppStoreConnectError.server(statusCode: 500, code: nil, detail: nil)])
    func aVersionMadeWithoutAnAnswerIsFound(error: any Error) async {
        let transport = FakePushTransport(createFailures: [Fixtures.createPath: error], remote: [Fixtures.lookup.numberPath: Fixtures.listed()])
        let controller = await push(via: transport)
        #expect(controller.doneCount == 1)
        #expect(controller.items.first?.createdID == "ver9")
        #expect(transport.sent.count == 1)
    }

    @Test func offlineIsNotLookedUp() async {
        let transport = FakePushTransport(createFailures: [Fixtures.createPath: URLError(.notConnectedToInternet)])
        _ = await push(via: transport)
        #expect(transport.fetched.isEmpty)
        #expect(queue.change(id: Fixtures.creation.id) != nil)
    }
}
