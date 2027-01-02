//
//  AppStoreConnectSharedReadTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The same read asked twice while the first is on its way is one request.
@Suite("AppStoreConnectReads · one request", .timeLimit(.minutes(5)))
struct AppStoreConnectSharedReadTests {
    private static let versions = CannedHTTPResponse(
        body: #"{"data":[{"type":"appStoreVersions","id":"v1","attributes":{"versionString":"1.4"}}]}"#
    )
    private static let refusal = CannedHTTPResponse(statusCode: 403, body: #"{"errors":[{"status":"403","code":"FORBIDDEN_ERROR"}]}"#)

    private func client(_ transport: HeldHTTPTransport, keyID: String = TestKeys.keyID) -> AppStoreConnectClient {
        var client = AppStoreConnectClient(credentials: TestKeys.credentials(keyID: keyID), transport: transport)
        client.readRetry = .never
        return client
    }

    private func transport(_ response: CannedHTTPResponse = Self.versions) -> HeldHTTPTransport {
        HeldHTTPTransport(routes: [("/appStoreVersions", response)])
    }

    @Test func theSameReadOnItsWayIsOneRequest() async throws {
        let transport = transport()
        let client = client(transport)
        async let first = client.appStoreVersions(appID: "1")
        async let second = client.appStoreVersions(appID: "1")
        // App Information decodes the same answer its own way.
        async let third = client.appStoreVersionReleases(appID: "1")
        await HeldHTTPTransport.until { client.reads.waitingCount == 3 }
        transport.open()
        #expect(try await first.map(\.id) == ["v1"])
        #expect(try await second.map(\.id) == ["v1"])
        #expect(try await third.map(\.id) == ["v1"])
        #expect(transport.requests.count == 1)
    }

    @Test func otherReadsGoOnTheirOwn() async throws {
        let transport = transport()
        let client = client(transport)
        async let first = client.appStoreVersions(appID: "1")
        async let second = client.appStoreVersions(appID: "2")
        await HeldHTTPTransport.until { transport.arrived == 2 }
        transport.open()
        _ = try await (first, second)
        #expect(transport.requests.count == 2)
    }

    @Test func twoKeysNeverShareAnAnswer() async throws {
        let transport = transport()
        let mine = client(transport, keyID: "AAAAAAAAAA")
        var other = client(transport, keyID: "BBBBBBBBBB")
        other.reads = mine.reads
        async let first = mine.appStoreVersions(appID: "1")
        async let second = other.appStoreVersions(appID: "1")
        await HeldHTTPTransport.until { transport.arrived == 2 }
        transport.open()
        _ = try await (first, second)
        #expect(transport.requests.count == 2)
    }

    /// A conflict check reads what's there now, not what a section asked.
    @Test func whatAPushReadsIsItsOwnRequest() async throws {
        let transport = transport()
        let client = client(transport)
        async let section = client.appStoreVersions(appID: "1")
        async let check = client.fetch("/v1/apps/1/appStoreVersions?limit=200")
        await HeldHTTPTransport.until { transport.arrived == 2 }
        transport.open()
        _ = try await (section, check)
        #expect(transport.requests.count == 2)
    }

    // MARK: - Cancelling

    @Test func oneCallerLeavingDoesntCancelTheOthers() async throws {
        let transport = transport()
        let client = client(transport)
        let leaving = Task { try await client.appStoreVersions(appID: "1") }
        let staying = Task { try await client.appStoreVersions(appID: "1") }
        await HeldHTTPTransport.until { client.reads.waitingCount == 2 }
        leaving.cancel()
        // It stops waiting at once: nothing was answered yet.
        await #expect(throws: CancellationError.self) { try await leaving.value }
        #expect(client.reads.waitingCount == 1)
        transport.open()
        #expect(try await staying.value.map(\.id) == ["v1"])
        #expect(transport.cancelled == 0)
        #expect(transport.requests.count == 1)
    }

    @Test func theLastCallerLeavingCancelsTheRequest() async {
        let transport = transport()
        let client = client(transport)
        let callers = (0..<2).map { _ in Task { try await client.appStoreVersions(appID: "1") } }
        await HeldHTTPTransport.until { client.reads.waitingCount == 2 && transport.arrived == 1 }
        for caller in callers {
            caller.cancel()
            await #expect(throws: CancellationError.self) { try await caller.value }
        }
        await HeldHTTPTransport.until { transport.cancelled == 1 }
        #expect(transport.requests.isEmpty)
    }

    /// The next caller doesn't wait for a request that was given up.
    @Test func aReadAfterACancelledOneAsksAgain() async throws {
        let transport = transport()
        let client = client(transport)
        let leaving = Task { try await client.appStoreVersions(appID: "1") }
        await HeldHTTPTransport.until { transport.arrived == 1 }
        leaving.cancel()
        _ = await leaving.result
        transport.open()
        #expect(try await client.appStoreVersions(appID: "1").map(\.id) == ["v1"])
    }

    @Test func aCallerCancelledBeforeItAsksAsksNothing() async {
        let transport = transport()
        let client = client(transport)
        let caller = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await client.appStoreVersions(appID: "1")
        }
        await #expect(throws: CancellationError.self) { try await caller.value }
        #expect(transport.arrived == 0)
        #expect(client.reads.waitingCount == 0)
    }

    // MARK: - Errors

    @Test func anErrorReachesEveryoneAndIsntKept() async throws {
        let transport = transport(Self.refusal)
        let client = client(transport).sharingReads
        let callers = (0..<2).map { _ in Task { try await client.appStoreVersions(appID: "1") } }
        await HeldHTTPTransport.until { client.reads.waitingCount == 2 }
        transport.open()
        for caller in callers {
            await #expect(throws: AppStoreConnectError.self) { try await caller.value }
        }
        #expect(transport.requests.count == 1)
        _ = try? await client.appStoreVersions(appID: "1")
        #expect(transport.requests.count == 2)
    }

    // MARK: - Writes

    /// What's on its way may be from before the write: who waits gets it,
    /// who asks after it doesn't.
    @Test func aReadAfterAWriteDoesntJoinOneFromBeforeIt() async throws {
        let transport = transport()
        let client = client(transport)
        async let before = client.appStoreVersions(appID: "1")
        await HeldHTTPTransport.until { transport.arrived == 1 }
        client.reads.forget()
        async let after = client.appStoreVersions(appID: "1")
        await HeldHTTPTransport.until { transport.arrived == 2 }
        transport.open()
        _ = try await (before, after)
        #expect(transport.requests.count == 2)
    }
}
