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
