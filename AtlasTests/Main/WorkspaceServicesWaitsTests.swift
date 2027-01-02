//
//  WorkspaceServicesWaitsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The services a section is handed wait for Apple; the window's own and
/// made-up ones don't.
@MainActor
@Suite("WorkspaceServices · waiting for Apple")
struct WorkspaceServicesWaitsTests {
    private let app = StoreApp(id: "1", name: "Lumen", bundleID: "com.example.lumen")
    private let clock = AppleWaitTestClock()
    private let refusal = CannedHTTPResponse(statusCode: 429, body: "{}")
    private let empty = CannedHTTPResponse(body: #"{"data":[]}"#)

    private func services(_ transport: FakeHTTPTransport) -> WorkspaceServices {
        var client = AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
        client.now = { AppleWaitTestClock.start }
        client.readRetry = .immediate
        client.tokens = AppStoreConnectTokenCache()
        client.quota = AppStoreConnectQuota()
        client.waits = clock.center
        return .live(client: client)
    }

    @Test func aSectionsServicesWait() async throws {
        let transport = FakeHTTPTransport([refusal, empty])
        let services = services(transport).waiting(as: .reviews)
        let read = Task { try await services.reviews.currentVersion(for: app) }
        await HeldHTTPTransport.until { clock.center.heldCount == 1 }
        #expect(clock.center.isWaiting(.reviews))
        #expect(!clock.center.isWaiting(.storePage))
        await clock.move(to: RateLimitReadings.lifetime)
        #expect(try await read.value == nil)
        #expect(transport.requests.count == 2)
    }

    @Test func theWindowsOwnDont() async {
        let services = services(FakeHTTPTransport([refusal]))
        await #expect(throws: AppStoreConnectError.rateLimited) { try await services.reviews.currentVersion(for: app) }
    }

    /// The version's state is read by the window: as the Overview's, it
    /// waits too.
    @Test func whatTheWindowReadsForASectionWaits() async throws {
        let services = services(FakeHTTPTransport([]))
        let apple = AppleWaitTestApple()
        let read = Task { try await services.outlasting(as: .overview) { try apple.answer(to: "status") } }
        await HeldHTTPTransport.until { clock.center.heldCount == 1 }
        #expect(clock.center.isWaiting(.overview))
        apple.refuses = false
        await clock.move(to: RateLimitReadings.lifetime)
        #expect(try await read.value == "status")
    }

    @Test func theAppListIsReadAgainByItself() async {
        let services = services(FakeHTTPTransport([]))
        let list = FakeAppListServices()
        list.error = AppStoreConnectError.rateLimited
        let library = AppListViewModel(services: list)
        let load = Task { await services.load(library, as: .overview) }
        await HeldHTTPTransport.until { clock.center.heldCount == 1 }
        #expect(library.lastError != nil)
        list.error = nil
        await clock.move(to: RateLimitReadings.lifetime)
        await load.value
        #expect(library.lastError == nil)
    }

    /// The Sample App asks Apple nothing, so it never waits.
    @Test func madeUpServicesNeverWait() async throws {
        let services = WorkspaceServices.debug.waiting(as: .reviews)
        #expect(services.waits == nil)
        #expect(services.reviews is SampleReviewsServices)
        await #expect(throws: AppStoreConnectError.rateLimited) {
            try await services.outlasting(as: .overview) { throw AppStoreConnectError.rateLimited }
        }
    }
}
