//
//  PushControllerQueuedVersionTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Pushing "Create version 2.0" with the texts written for it: the version
/// is created first, then its texts go into the localizations App Store
/// Connect copied into it, and its App Review details are made when it has
/// none.
@MainActor
@Suite("Push a new version's texts")
struct PushControllerQueuedVersionTests {
    private typealias Fixtures = NewVersionPushFixtures

    private let queue = ChangeQueue()
    private static let appInfos = "/v1/apps/app1/appInfos?fields%5BappInfos%5D=state&limit=50"

    private func review(_ field: String, _ value: String) -> PendingChange {
        Fixtures.text(field, path: "/v1/appStoreReviewDetails/\(Fixtures.queued.reviewDetailToken)", type: "appStoreReviewDetails", value: value)
    }

    private func push(_ changes: [PendingChange], via transport: any PushTransport) async -> PushController {
        queue.upsert(contentsOf: changes)
        return await Fixtures.push(queue, via: transport)
    }

    /// Starting, writing and taking it back ask App Store Connect for
    /// nothing.
    @Test func startingWritingAndUndoingMakeNoRequest() {
        let transport = FakePushTransport()
        let controller = Fixtures.controller(queue, transport)
        queue.startDraft(StoreVersionDraft(appID: "app1", version: Fixtures.version))
        #expect(queue.changes.isEmpty, "Starting puts nothing in Review & Push")
        queue.upsert(Fixtures.whatsNew)
        #expect(queue.changes.map(\.id) == [Fixtures.creation.id, "text.whatsNew"])
        queue.discard(ids: ["text.whatsNew"])
        #expect(queue.changes.isEmpty, "The creation leaves with the last text")
        #expect(transport.sent.isEmpty)
        #expect(transport.fetched.isEmpty)
        #expect(controller.phase == .idle)
    }

    @Test func theVersionIsCreatedThenItsTextsGoIntoIt() async throws {
        let transport = FakePushTransport(remote: [Fixtures.localizations(): Fixtures.english], responses: Fixtures.created)
        // Queued before the version, still sent after it.
        let controller = await push([Fixtures.whatsNew, Fixtures.creation], via: transport)
        #expect(Fixtures.whatsNew.dependsOn == Fixtures.creation.id)
        #expect(controller.doneCount == 1, "The version is a step of the push")
        #expect(controller.items.count == 2)
        #expect(queue.changes.isEmpty)
        #expect(transport.sent.map(\.path) == [Fixtures.createPath, "/v1/appStoreVersionLocalizations/loc-en"])
        #expect(transport.sent.map(\.method) == [.post, .patch], "Apple copied the page: it's updated, not made")
        let body = try #require(transport.sent.last?.body.flatMap { String(data: $0, encoding: .utf8) })
        #expect(body.contains(#""id":"loc-en""#))
        #expect(!body.contains("{queuedVersion"))
        // Only what App Store Connect copied is there: nothing to compare.
        #expect(transport.fetched == [Fixtures.localizations()])
    }

    /// App Store Connect is still copying the pages on the first read.
    @Test func aPageThatComesLateIsWaitedFor() async {
        let transport = StepwisePushTransport(
            answers: [Fixtures.localizations(): [Fixtures.none, Fixtures.english]], responses: Fixtures.created
        )
        let controller = await push([Fixtures.whatsNew], via: transport)
        #expect(controller.doneCount == 1)
        #expect(transport.fetched == [Fixtures.localizations(), Fixtures.localizations()])
        #expect(transport.sent.last?.path == "/v1/appStoreVersionLocalizations/loc-en")
    }

    /// Texts alone, for a version nobody asked for by name: what creates it
    /// is queued with them, and goes first, once.
    @Test func textsBringTheVersionAlong() async {
        let transport = FakePushTransport(remote: [Fixtures.localizations(): Fixtures.english], responses: Fixtures.created)
        let controller = await push([Fixtures.whatsNew, Fixtures.localized("keywords", "diary,mood")], via: transport)
        #expect(controller.doneCount == 2)
        #expect(controller.totalCount == 2)
        #expect(queue.changes.isEmpty)
        #expect(transport.sent.first?.path == Fixtures.createPath)
        #expect(transport.sent.count { $0.path == Fixtures.createPath } == 1)
    }

    /// Only a text was picked: what creates its version goes with it.
    @Test func aPickedTextBringsItsVersion() async {
        let transport = FakePushTransport(remote: [Fixtures.localizations(): Fixtures.english], responses: Fixtures.created)
        queue.upsert(contentsOf: [Fixtures.whatsNew])
        let controller = Fixtures.controller(queue, transport)
        controller.push([Fixtures.whatsNew])
        await controller.waitUntilFinished()
        #expect(transport.sent.map(\.path) == [Fixtures.createPath, "/v1/appStoreVersionLocalizations/loc-en"])
    }

    /// The subtitle goes into the app info being prepared with the new
    /// version, not the live one.
    @Test func itsSubtitleGoesIntoTheAppInfoBeingPrepared() async {
        let infos = Data(#"""
        {"data":[{"id":"info-live","attributes":{"state":"READY_FOR_DISTRIBUTION"}},
                 {"id":"info-next","attributes":{"state":"PREPARE_FOR_SUBMISSION"}}]}
        """#.utf8)
        let english = Data(#"{"data":[{"id":"ail-en","attributes":{"locale":"en-US"}}]}"#.utf8)
        let infoLocalizations = "/v1/appInfos/info-next/appInfoLocalizations?fields%5BappInfoLocalizations%5D=locale&limit=50"
        let transport = FakePushTransport(remote: [Self.appInfos: infos, infoLocalizations: english], responses: Fixtures.created)
        let subtitle = Fixtures.text("subtitle", path: "/v1/appInfoLocalizations/\(Fixtures.queued.appInfoLocalizationToken(.englishUS))",
                                     type: "appInfoLocalizations", value: "Reflect every week")
        let category = Fixtures.text("primaryCategory", path: "/v1/appInfos/\(Fixtures.queued.appInfoToken)", type: "appInfos", value: "x")
        let controller = await push([Fixtures.creation, subtitle, category], via: transport)
        #expect(controller.doneCount == 2)
        // The two go side by side after the version, and read its app info once.
        #expect(transport.sent.first?.path == Fixtures.createPath)
        #expect(Set(transport.sent.dropFirst().map(\.path)) == ["/v1/appInfoLocalizations/ail-en", "/v1/appInfos/info-next"])
        #expect(transport.fetched.sorted() == [Self.appInfos, infoLocalizations].sorted())
    }

    /// Nothing of the live app info can change: without one being prepared,
    /// the category isn't sent there.
    @Test func theLiveAppInfoIsNeverWrittenTo() async {
        let infos = Data(#"{"data":[{"id":"info-live","attributes":{"state":"READY_FOR_DISTRIBUTION"}}]}"#.utf8)
        let transport = FakePushTransport(remote: [Self.appInfos: infos], responses: Fixtures.created)
        let category = Fixtures.text("primaryCategory", path: "/v1/appInfos/\(Fixtures.queued.appInfoToken)", type: "appInfos", value: "x")
        let controller = await push([Fixtures.creation, category], via: transport)
        #expect(controller.doneCount == 0)
        #expect(transport.sent.map(\.path) == [Fixtures.createPath])
        #expect(queue.changes.map(\.id) == [category.id])
    }

    @Test func itsAppReviewDetailsAreMadeWithTheFirstFieldThenWrittenInto() async throws {
        var responses = Fixtures.created
        responses["/v1/appStoreReviewDetails"] = Data(#"{"data":{"type":"appStoreReviewDetails","id":"rd1"}}"#.utf8)
        let transport = FakePushTransport(responses: responses)
        let controller = await push(
            [Fixtures.creation, review("notes", "Use the demo account."), review("contactEmail", "dev@example.com")], via: transport
        )
        #expect(controller.doneCount == 2)
        #expect(transport.sent.map(\.method) == [.post, .post, .patch])
        #expect(transport.sent.map(\.path) == [Fixtures.createPath, "/v1/appStoreReviewDetails", "/v1/appStoreReviewDetails/rd1"])
        let made = try #require(transport.sent[1].body.flatMap { String(data: $0, encoding: .utf8) })
        #expect(made.contains(#""notes":"Use the demo account.""#))
        #expect(made.contains(#""appStoreVersion":{"data":{"id":"ver9","type":"appStoreVersions"}}"#))
        #expect(transport.fetched == ["/v1/appStoreVersions/ver9/appStoreReviewDetail"])
    }
}
