//
//  AppStoreConnectKeptReadTests.swift
//  AtlasTests
//

import Foundation
import Synchronization
import Testing
@testable import Atlas

/// The answers several sections share, kept a few minutes: only for who
/// says it takes one, and never past a write.
@Suite("AppStoreConnectReads · kept answers", .timeLimit(.minutes(5)))
struct AppStoreConnectKeptReadTests {
    private static let versions = CannedHTTPResponse(
        body: #"{"data":[{"type":"appStoreVersions","id":"v1","attributes":{"versionString":"1.4"}}]}"#
    )

    /// A clock the test moves.
    private final class Clock: Sendable {
        private let date = Mutex(Date(timeIntervalSince1970: 1_800_000_000))
        var now: Date { date.withLock { $0 } }
        func move(by seconds: TimeInterval) { date.withLock { $0 += seconds } }
    }

    private let clock = Clock()
    private let transport = FakeHTTPTransport([], routes: [
        ("/appStoreVersions", versions),
        ("/appInfos", CannedHTTPResponse(body: #"{"data":[]}"#)),
        ("/apps?", CannedHTTPResponse(body: #"{"data":[]}"#)),
        ("/refused", CannedHTTPResponse(statusCode: 409, body: "{}")),
        ("/accepted", CannedHTTPResponse(body: "{}")),
    ])

    private func client(keyID: String = TestKeys.keyID) -> AppStoreConnectClient {
        var client = AppStoreConnectClient(credentials: TestKeys.credentials(keyID: keyID), transport: transport)
        client.now = { [clock] in clock.now }
        client.readRetry = .never
        return client
    }

    private var requestCount: Int { transport.requests.count }

    /// Nobody gets an answer from before by not thinking of it.
    @Test func aClientAsksAppleUnlessItSaysOtherwise() async throws {
        let client = client()
        _ = try await client.appStoreVersions(appID: "1")
        _ = try await client.appStoreVersions(appID: "1")
        #expect(requestCount == 2)
    }

    @Test func aSectionTakesWhatAnotherJustRead() async throws {
        let client = client()
        _ = try await client.sharingReads.appStoreVersions(appID: "1")
        let releases = try await client.sharingReads.appStoreVersionReleases(appID: "1")
        #expect(releases.map(\.id) == ["v1"])
        #expect(requestCount == 1)
    }

    /// The release card asks Apple, and what it reads is the newest there
    /// is for the sections.
    @Test func aFreshReadReplacesTheKeptOne() async throws {
        let client = client()
        _ = try await client.sharingReads.appStoreVersions(appID: "1")
        clock.move(by: AppStoreConnectReads.lifetime - 1)
        _ = try await client.appStoreVersions(appID: "1")
        clock.move(by: 10)
        _ = try await client.sharingReads.appStoreVersions(appID: "1")
        #expect(requestCount == 2)
    }

    /// Analytics names a cause from the screenshots, prices and countries
    /// other sections read a moment ago, and App Review's checks start
    /// from the age rating: none of it is asked twice.
    @Test func screenshotsPricesAndRatingsAreSharedToo() async throws {
        let empty = CannedHTTPResponse(body: #"{"data":[]}"#)
        let one = CannedHTTPResponse(body: #"{"data":null}"#)
        let transport = FakeHTTPTransport([], routes: [
            ("/ageRatingDeclaration", one), ("/appAvailabilityV2", one), ("/appInfos/info?", one), ("/apps/1?", one), ("/v", empty),
        ])
        var client = AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
        client.now = { [clock] in clock.now }
        func read(_ client: AppStoreConnectClient) async throws {
            _ = try await client.liveScreenshotSets(localizationID: "en", locale: "en-US")
            _ = try await client.livePreviewSets(localizationID: "en", locale: "en-US")
            _ = try await client.pricedSubscriptionGroups(appID: "1")
            _ = try await client.pricedInAppPurchases(appID: "1")
            _ = try await client.subscriptionPrices(subscriptionID: "monthly")
            _ = try await client.equalizations(pricePointID: "point")
            _ = try await client.inAppPurchasePrices(scheduleID: "schedule", automatic: false)
            _ = try await client.appInformationApp(appID: "1")
            _ = try await client.appInfoDetail(appInfoID: "info")
            _ = try await client.ageRatingDeclaration(appInfoID: "info")
            _ = try await client.territoryAgeRatings(appInfoID: "info")
            _ = try await client.appEncryptionDeclarations(appID: "1")
            _ = try await client.appAvailability(appID: "1")
            _ = try await client.saleTerritoryAvailabilities(availabilityID: "1")
        }
        try await read(client.sharingReads)
        #expect(transport.requests.count == 14)
        try await read(client.sharingReads)
        #expect(transport.requests.count == 14, "The second section asks Apple nothing")
        // A push and an assistant's tool still read what's there now.
        try await read(client.sharingReads.askingApple)
        #expect(transport.requests.count == 28)
    }

    /// The demo account's password isn't left in what's kept, and a build
    /// Apple is processing changes by itself.
    @Test func theReviewDetailsAndTheBuildAreAlwaysAsked() async throws {
        let transport = FakeHTTPTransport([], routes: [("/v1/", CannedHTTPResponse(body: #"{"data":null}"#))])
        let client = AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport).sharingReads
        for _ in 0..<2 {
            _ = try await client.appStoreReviewDetail(versionID: "v1")
            _ = try await client.versionBuild(versionID: "v1")
        }
        #expect(transport.requests.count == 4)
    }

    @Test func onlyWhatSectionsShareIsKept() async throws {
        let client = client().sharingReads
        _ = try await client.apps()
        _ = try await client.apps()
        #expect(requestCount == 2)
    }

    @Test func itLastsAFewMinutes() async throws {
        let client = client().sharingReads
        _ = try await client.appStoreVersions(appID: "1")
        clock.move(by: AppStoreConnectReads.lifetime - 1)
        _ = try await client.appStoreVersions(appID: "1")
        #expect(requestCount == 1)
        clock.move(by: 1)
        _ = try await client.appStoreVersions(appID: "1")
        #expect(requestCount == 2)
        #expect(AppStoreConnectReads.lifetime <= 5 * 60)
    }

    /// Reads run side by side: a slow one asked first and answered last
    /// doesn't take away what was asked after it.
    @Test func aSlowReadLeavesTheLaterAnswersKept() async throws {
        let reads = AppStoreConnectReads()
        let start = clock.now
        func key(_ path: String) throws -> AppStoreConnectReads.Key {
            try AppStoreConnectReads.Key(keyID: "K", url: #require(URL(string: "https://example.invalid/\(path)")), accept: nil, kind: .shared)
        }
        let (slow, quick) = try (key("slow"), key("quick"))
        let (gate, open) = AsyncStream.makeStream(of: Void.self)
        let answer = HTTPURLResponse()
        let slowRead = Task {
            try await reads.answer(to: slow, at: start) {
                for await _ in gate {}
                return (Data(), answer)
            }
        }
        await HeldHTTPTransport.until { reads.waitingCount == 1 }
        _ = try await reads.answer(to: quick, at: start + 1) { (Data(), answer) }
        open.finish()
        _ = try await slowRead.value
        #expect(reads.kept(quick, at: start + 2) != nil)
        #expect(reads.kept(slow, at: start + 2) != nil)
        // The old ones still go.
        _ = try await reads.answer(to: key("later"), at: start + AppStoreConnectReads.lifetime + 1) { (Data(), answer) }
        #expect(reads.kept(quick, at: start + 2) == nil)
    }

    @Test func aClockSetBackKeepsNothing() async throws {
        let client = client().sharingReads
        _ = try await client.appStoreVersions(appID: "1")
        clock.move(by: -60)
        _ = try await client.appStoreVersions(appID: "1")
        #expect(requestCount == 2)
    }

    // MARK: - What empties it

    /// One Apple refused may have been made too.
    @Test(arguments: ["/v1/accepted", "/v1/refused"])
    func aWriteEmptiesIt(path: String) async throws {
        let client = client()
        _ = try await client.sharingReads.appStoreVersions(appID: "1")
        _ = try await client.sharingReads.appInfos(appID: "1")
        _ = try? await client.send(PushRequest(method: .patch, path: path))
        _ = try await client.sharingReads.appStoreVersions(appID: "1")
        _ = try await client.sharingReads.appInfos(appID: "1")
        #expect(transport.requests.count { $0.httpMethod == "GET" } == 4)
    }

    /// Two keys can be the same account's.
    @Test func aWriteWithAnotherKeyEmptiesItToo() async throws {
        let mine = client(keyID: "AAAAAAAAAA")
        var other = client(keyID: "BBBBBBBBBB")
        other.reads = mine.reads
        _ = try await mine.sharingReads.appStoreVersions(appID: "1")
        _ = try await other.send(PushRequest(method: .patch, path: "/v1/accepted"))
        _ = try await mine.sharingReads.appStoreVersions(appID: "1")
        #expect(transport.requests.count { $0.httpMethod == "GET" } == 2)
    }

    /// Refresh, and a key that's replaced or removed.
    @Test func forgettingEmptiesIt() async throws {
        let client = client().sharingReads
        _ = try await client.appStoreVersions(appID: "1")
        client.reads.forget()
        _ = try await client.appStoreVersions(appID: "1")
        #expect(requestCount == 2)
    }

    @Test func anotherKeyReadsItsOwn() async throws {
        let mine = client(keyID: "AAAAAAAAAA")
        var other = client(keyID: "BBBBBBBBBB")
        other.reads = mine.reads
        _ = try await mine.sharingReads.appStoreVersions(appID: "1")
        _ = try await other.sharingReads.appStoreVersions(appID: "1")
        #expect(requestCount == 2)
    }

    // MARK: - Who never takes one

    @Test func aPushNeverTakesAKeptAnswer() async throws {
        let client = client().sharingReads
        _ = try await client.appStoreVersions(appID: "1")
        _ = try await client.fetch("/v1/apps/1/appStoreVersions?limit=200")
        #expect(requestCount == 2)
        _ = try await client.askingApple.appStoreVersions(appID: "1")
        #expect(requestCount == 3)
    }

    /// The services a push, the release card and assistants' tools get read
    /// what's there now; only the sections' share.
    @MainActor
    @Test func onlyTheSectionsServicesShare() async {
        let app = StoreApp(id: "1", name: "Lumen", bundleID: "com.example.lumen")
        let services = WorkspaceServices.live(client: client())
        _ = try? await services.sharingReads.reviews.currentVersion(for: app)
        _ = try? await services.sharingReads.reviews.currentVersion(for: app)
        #expect(requestCount == 1)
        _ = try? await services.reviews.currentVersion(for: app)
        #expect(requestCount == 2)
    }
}
