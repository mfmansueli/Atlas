//
//  AppStoreConnectClientWaitsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Which requests wait when Apple answers 429: a section's reads, and no
/// one else's.
@MainActor
@Suite("AppStoreConnectClient · waiting for Apple")
struct AppStoreConnectClientWaitsTests {
    private let clock = AppleWaitTestClock()
    private let refusal = CannedHTTPResponse(statusCode: 429, body: #"{"errors":[{"status":"429","code":"RATE_LIMIT_EXCEEDED"}]}"#)
    private let empty = CannedHTTPResponse(body: #"{"data":[]}"#)

    private func client(_ transport: FakeHTTPTransport, waits: Bool = true) -> AppStoreConnectClient {
        var client = AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
        client.now = { AppleWaitTestClock.start }
        client.readRetry = .immediate
        client.tokens = AppStoreConnectTokenCache()
        client.quota = AppStoreConnectQuota()
        client.waits = waits ? clock.center : nil
        return client
    }

    @Test func aSectionsReadWaitsAndGoesOn() async throws {
        let transport = FakeHTTPTransport([refusal, empty])
        let client = client(transport).waiting(as: .reviews)
        let read = Task { try await client.apps() }
        await HeldHTTPTransport.until { clock.center.heldCount == 1 }
        await clock.move(to: 5)
        let wait = try #require(clock.center.visible[.reviews])
        #expect(wait.isLong)
        #expect(wait.isEstimate, "Apple's answer doesn't say when")
        await clock.move(to: RateLimitReadings.lifetime)
        #expect(try await read.value.isEmpty)
        #expect(transport.requests.count == 2)
    }

    @Test func whatAppleSaysIsTheEnd() async throws {
        var refusal = refusal
        refusal.headers = ["X-Rate-Limit": "user-hour-lim:3600;user-hour-rem:0;", "Retry-After": "480"]
        let client = client(FakeHTTPTransport([refusal])).waiting(as: .reviews)
        let read = Task { try await client.apps() }
        await HeldHTTPTransport.until { clock.center.heldCount == 1 }
        await clock.move(to: 5)
        let wait = try #require(clock.center.visible[.reviews])
        #expect(wait.until == AppleWaitTestClock.start + 480)
        #expect(!wait.isEstimate)
        read.cancel()
    }

    /// The sidebar's numbers and an assistant's tools have to know, and the
    /// sections are told what Apple said.
    @Test func anyoneElsesFailsAtOnceAndTellsTheSections() async throws {
        let transport = FakeHTTPTransport([refusal, empty])
        let client = client(transport)
        await #expect(throws: AppStoreConnectError.rateLimited) { try await client.apps() }
        let section = Task { try await client.waiting(as: .storePage).apps() }
        await HeldHTTPTransport.until { clock.center.heldCount == 1 }
        #expect(transport.requests.count == 1, "held back without asking Apple")
        section.cancel()
    }

    /// A push has its own pause, which this doesn't change: a write fails
    /// at once whoever sends it, and so does what the push reads.
    @Test func aPushNeverWaitsHere() async {
        let transport = FakeHTTPTransport([refusal, refusal])
        let section = client(transport).waiting(as: .storePage)
        let client = section.askingApple
        #expect(client.waitingSection == nil)
        await #expect(throws: AppStoreConnectError.rateLimited) {
            try await section.send(PushRequest(method: .patch, path: "/v1/appStoreVersionLocalizations/1"))
        }
        await #expect(throws: AppStoreConnectError.rateLimited) {
            try await client.fetch("/v1/appStoreVersions/1")
        }
        #expect(clock.center.heldCount == 0)
        #expect(transport.requests.count == 2)
    }

    /// Sections read some things by their path, as a push does.
    @Test func whatASectionFetchesWaits() async throws {
        let transport = FakeHTTPTransport([refusal, empty])
        let client = client(transport).waiting(as: .screenshots)
        let read = Task { try await client.fetch("/v1/assetLibraries/1") }
        await HeldHTTPTransport.until { clock.center.heldCount == 1 }
        await clock.move(to: RateLimitReadings.lifetime)
        _ = try await read.value
        #expect(transport.requests.count == 2)
    }

    @Test func withoutAPlaceToWaitItsAnError() async {
        let client = client(FakeHTTPTransport([refusal]), waits: false).waiting(as: .reviews)
        #expect(client.waitingSection == nil)
        await #expect(throws: AppStoreConnectError.rateLimited) { try await client.apps() }
    }

    @Test func whoKeepsWhatItHasIsToldAtOnce() async throws {
        let client = client(FakeHTTPTransport([refusal])).waiting(as: .analytics)
        await #expect(throws: AppStoreConnectError.rateLimited) { try await client.failingAtOnce.apps() }
        let wait = Task { try await client.outlastWait() }
        await HeldHTTPTransport.until { clock.center.heldCount == 1 }
        await clock.move(to: RateLimitReadings.lifetime)
        #expect(try await wait.value)
        #expect(try await !client.failingAtOnce.outlastWait())
    }
}
