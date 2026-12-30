//
//  AppStoreConnectPartRetryTests.swift
//  AtlasTests
//

import Foundation
import Synchronization
import Testing
@testable import Atlas

/// A part of a file that didn't get through goes again; what Apple refuses
/// doesn't.
@Suite("App Store Connect · parts sent again")
struct AppStoreConnectPartRetryTests {
    private static let operation = ScreenshotUploadOperation(method: "PUT", url: "https://upload.example/1", offset: 0, length: 3)

    private static func client(_ transport: FakeHTTPTransport, _ retry: AppStoreConnectPartRetry = .immediate) -> AppStoreConnectClient {
        var client = AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
        client.partRetry = retry
        return client
    }

    @Test func aPartThatFailedOnApplesSideGoesAgain() async throws {
        let transport = FakeHTTPTransport([CannedHTTPResponse(statusCode: 500, body: ""), CannedHTTPResponse(body: "")])
        try await Self.client(transport).upload(Self.operation, data: Data([1, 2, 3])) { _ in }
        #expect(transport.requests.map(\.httpBody) == [Data([1, 2, 3]), Data([1, 2, 3])])
    }

    @Test func aRefusedPartDoesnt() async {
        let transport = FakeHTTPTransport([CannedHTTPResponse(statusCode: 403, body: ""), CannedHTTPResponse(body: "")])
        await #expect(throws: AppStoreConnectError.self) {
            try await Self.client(transport).upload(Self.operation, data: Data([1, 2, 3])) { _ in }
        }
        #expect(transport.requests.count == 1)
    }

    @Test func theLastFailureIsThrownAfterTheLastTry() async {
        let tries = Mutex(0)
        let waits = Mutex<[Duration]>([])
        let retry = AppStoreConnectPartRetry(pauses: [.seconds(1), .seconds(4)]) { pause in waits.withLock { $0.append(pause) } }
        await #expect(throws: URLError.self) {
            try await retry.run {
                tries.withLock { $0 += 1 }
                throw URLError(.networkConnectionLost)
            }
        }
        #expect(tries.withLock { $0 } == 3)
        #expect(waits.withLock { $0 } == [.seconds(1), .seconds(4)])
    }

    @Test func aCancelledPushStops() async {
        let tries = Mutex(0)
        await #expect(throws: URLError.self) {
            try await AppStoreConnectPartRetry.immediate.run {
                tries.withLock { $0 += 1 }
                throw URLError(.cancelled)
            }
        }
        #expect(tries.withLock { $0 } == 1)
    }
}
