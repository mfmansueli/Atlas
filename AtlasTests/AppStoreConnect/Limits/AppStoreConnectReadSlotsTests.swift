//
//  AppStoreConnectReadSlotsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

@Suite("AppStoreConnectReadSlots", .timeLimit(.minutes(5)))
struct AppStoreConnectReadSlotsTests {
    private func client(_ transport: HeldHTTPTransport, slots: Int) -> AppStoreConnectClient {
        var client = AppStoreConnectClient(credentials: TestKeys.credentials(), transport: transport)
        client.readRetry = .never
        return client.limited(to: AppStoreConnectReadSlots(count: slots))
    }

    private func transport() -> HeldHTTPTransport {
        HeldHTTPTransport(routes: [("/appInfos", CannedHTTPResponse(body: #"{"data":[]}"#))])
    }

    @Test func neverMoreAtOnceThanItsCount() async throws {
        let transport = transport()
        let client = client(transport, slots: 2)
        let reads = (1...6).map { id in Task { try await client.appInfos(appID: "\(id)") } }
        await HeldHTTPTransport.until { transport.arrived == 2 && client.reads.waitingCount == 6 }
        transport.open()
        for read in reads {
            _ = try await read.value
        }
        #expect(transport.requests.count == 6)
        #expect(transport.mostRunning == 2)
    }

    /// The same read twice is one request: it takes one slot.
    @Test func whoWaitsForAnothersAnswerTakesNoSlot() async throws {
        let transport = transport()
        let client = client(transport, slots: 2)
        let reads = ["1", "1", "1", "2"].map { id in Task { try await client.appInfos(appID: id) } }
        await HeldHTTPTransport.until { transport.arrived == 2 && client.reads.waitingCount == 4 }
        transport.open()
        for read in reads {
            _ = try await read.value
        }
        #expect(transport.requests.count == 2)
    }

    @Test func oneCancelledWhileItWaitsGivesItsTurnToTheNext() async throws {
        let transport = transport()
        let client = client(transport, slots: 1)
        let first = Task { try await client.appInfos(appID: "1") }
        await HeldHTTPTransport.until { transport.arrived == 1 }
        let second = Task { try await client.appInfos(appID: "2") }
        await HeldHTTPTransport.until { client.reads.waitingCount == 2 }
        second.cancel()
        _ = await second.result
        let third = Task { try await client.appInfos(appID: "3") }
        await HeldHTTPTransport.until { client.reads.waitingCount == 2 }
        transport.open()
        _ = try await first.value
        _ = try await third.value
        #expect(transport.requests.compactMap { $0.url?.path() } == ["/v1/apps/1/appInfos", "/v1/apps/3/appInfos"])
    }

    @Test func anErrorGivesItsSlotBack() async throws {
        let slots = AppStoreConnectReadSlots(count: 1)
        await #expect(throws: URLError.self) { try await slots.use { throw URLError(.timedOut) } }
        #expect(try await slots.use { 1 } == 1)
    }
}
