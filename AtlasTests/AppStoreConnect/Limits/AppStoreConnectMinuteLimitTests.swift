//
//  AppStoreConnectMinuteLimitTests.swift
//  AtlasTests
//

import Foundation
import Synchronization
import Testing
@testable import Atlas

/// A 429 that passes in a moment is waited for; the hour's quota gone isn't.
@Suite("AppStoreConnectMinuteLimit", .timeLimit(.minutes(5)))
struct AppStoreConnectMinuteLimitTests {
    private static let hourLeft = "user-hour-lim:3600;user-hour-rem:3000;user-minute-lim:150;user-minute-rem:0;"
    private static let hourGone = "user-hour-lim:3600;user-hour-rem:0;user-minute-lim:150;user-minute-rem:90;"
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private let empty = CannedHTTPResponse(body: #"{"data":[]}"#)

    private func limit(_ headers: [String: String]) -> AppStoreConnectMinuteLimit? {
        let response = HTTPURLResponse(url: AppStoreConnectClient.baseURL, statusCode: 429, httpVersion: nil, headerFields: headers)!
        return AppStoreConnectMinuteLimit(response, at: start)
    }

    private func refusal(_ headers: [String: String]) -> CannedHTTPResponse {
        CannedHTTPResponse(statusCode: 429, body: #"{"errors":[{"status":"429","code":"RATE_LIMIT_EXCEEDED"}]}"#, headers: headers)
    }

    // MARK: - Telling them apart

    @Test func aMinuteWithoutRequestsLeftPasses() {
        #expect(limit(["X-Rate-Limit": Self.hourLeft]) == AppStoreConnectMinuteLimit())
        #expect(limit(["X-Rate-Limit": "user-minute-lim:150;user-minute-rem:0;"]) == AppStoreConnectMinuteLimit())
    }

    @Test func theHourGoneDoesnt() {
        #expect(limit(["X-Rate-Limit": Self.hourGone]) == nil)
        #expect(limit(["X-Rate-Limit": Self.hourGone, "Retry-After": "5"]) == nil)
    }

    @Test func anAnswerThatSaysNothingDoesnt() {
        #expect(limit([:]) == nil)
        #expect(limit(["X-Rate-Limit": "garbage"]) == nil)
    }

    @Test(arguments: [("12", 12), ("0", 0), (" 30 ", 30)])
    func retryAfterSaysHowLong(header: String, seconds: Int) {
        #expect(limit(["Retry-After": header]) == AppStoreConnectMinuteLimit(retryAfter: .seconds(seconds)))
    }

    /// 1,800,000,000 is Friday 15 January 2027, 08:00 GMT.
    @Test func retryAfterCanBeADate() {
        #expect(limit(["Retry-After": "Fri, 15 Jan 2027 08:00:20 GMT"]) == AppStoreConnectMinuteLimit(retryAfter: .seconds(20)))
        #expect(limit(["Retry-After": "Fri, 15 Jan 2027 07:59:00 GMT"]) == AppStoreConnectMinuteLimit(retryAfter: .seconds(0)))
    }

    @Test func aLongRetryAfterIsntAMinutes() {
        #expect(limit(["Retry-After": "1800", "X-Rate-Limit": Self.hourLeft]) == nil)
    }

    // MARK: - Waiting

    /// Records the waits asked for; each ends at once.
    private final class Waits: Sendable {
        private let all = Mutex<[Duration]>([])
        var durations: [Duration] { all.withLock { $0 } }
        func note(_ duration: Duration) { all.withLock { $0.append(duration) } }
    }

    private func client(_ transport: any HTTPTransport, sleep: @escaping @Sendable (Duration) async throws -> Void) -> AppStoreConnectClient {
        var client = AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
        client.now = { [start] in start }
        client.quota = AppStoreConnectQuota()
        client.readRetry = AppStoreConnectReadRetry(pauses: [.seconds(1)], minutePauses: [.seconds(10), .seconds(20)], sleep: sleep)
        return client
    }

    @Test func aReadWaitsForTheMinuteAndAsksAgain() async throws {
        let waits = Waits()
        let transport = FakeHTTPTransport([
            refusal(["X-Rate-Limit": Self.hourLeft]), refusal(["X-Rate-Limit": Self.hourLeft, "Retry-After": "7"]), empty,
        ])
        #expect(try await client(transport) { waits.note($0) }.apps().isEmpty)
        #expect(waits.durations == [.seconds(10), .seconds(7)])
        #expect(transport.requests.count == 3)
    }

    /// A conflict check too: it's a read.
    @Test func whatAPushReadsWaitsToo() async throws {
        let waits = Waits()
        let transport = FakeHTTPTransport([refusal(["Retry-After": "3"]), CannedHTTPResponse(body: "{}")])
        _ = try await client(transport) { waits.note($0) }.fetch("/v1/appInfoLocalizations/1")
        #expect(waits.durations == [.seconds(3)])
    }

    @Test func itGivesUpAfterAFewTries() async {
        let waits = Waits()
        let transport = FakeHTTPTransport([], routes: [("/v1/apps", refusal(["X-Rate-Limit": Self.hourLeft]))])
        await #expect(throws: AppStoreConnectError.rateLimited) { try await client(transport) { waits.note($0) }.apps() }
        #expect(waits.durations == [.seconds(10), .seconds(20)])
        #expect(transport.requests.count == 3)
    }

    @Test func theHourGoneIsSaidAtOnce() async {
        let waits = Waits()
        let transport = FakeHTTPTransport([refusal(["X-Rate-Limit": Self.hourGone]), empty])
        await #expect(throws: AppStoreConnectError.rateLimited) { try await client(transport) { waits.note($0) }.apps() }
        #expect(waits.durations.isEmpty)
        #expect(transport.requests.count == 1)
    }

    /// A push has its own way to wait.
    @Test func aWriteDoesntWait() async {
        let waits = Waits()
        let transport = FakeHTTPTransport([refusal(["Retry-After": "3"]), empty])
        await #expect(throws: AppStoreConnectError.rateLimited) {
            try await client(transport) { waits.note($0) }.send(PushRequest(method: .patch, path: "/v1/appInfoLocalizations/1"))
        }
        #expect(waits.durations.isEmpty)
        #expect(transport.requests.count == 1)
    }

    /// The waits every read has: past a whole minute, so its limit is over.
    @Test func theStandardWaitsOutlastAMinute() {
        let total = AppStoreConnectReadRetry.standard.minutePauses.reduce(Duration.zero, +)
        #expect(total > .seconds(60))
        #expect(total < .seconds(90))
    }

    // MARK: - Cancelling, and the others

    /// Waits until it's cancelled.
    private static let forever: @Sendable (Duration) async throws -> Void = { _ in
        while true {
            try Task.checkCancellation()
            await Task.yield()
        }
    }

    @Test func leavingStopsTheWait() async {
        let transport = FakeHTTPTransport([refusal(["Retry-After": "30"]), empty])
        let client = client(transport, sleep: Self.forever)
        let caller = Task { try await client.apps() }
        await HeldHTTPTransport.until { transport.requests.count == 1 }
        caller.cancel()
        await #expect(throws: CancellationError.self) { try await caller.value }
        #expect(client.reads.waitingCount == 0)
    }

    /// Even with one request at a time.
    @Test func otherReadsGoOnWhileOneWaits() async throws {
        let transport = FakeHTTPTransport([], routes: [("/v1/apps?", refusal(["Retry-After": "30"])), ("/appInfos", empty)])
        let client = client(transport, sleep: Self.forever).limited(to: AppStoreConnectReadSlots(count: 1))
        let waiting = Task { try await client.apps() }
        await HeldHTTPTransport.until { transport.requests.count == 1 }
        #expect(try await client.appInfos(appID: "1").isEmpty)
        waiting.cancel()
        _ = await waiting.result
    }
}
