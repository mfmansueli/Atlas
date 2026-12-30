//
//  AppStoreConnectClientPerformTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What every request goes through: one token for many, reads asked again
/// after a 5xx, writes sent once whatever happens.
@Suite("AppStoreConnectClient · every request")
struct AppStoreConnectClientPerformTests {
    private let tokens = AppStoreConnectTokenCache()
    private let credentials = TestKeys.credentials()
    private let failure = CannedHTTPResponse(statusCode: 500, body: #"{"errors":[{"status":"500","code":"UNEXPECTED_ERROR","detail":"Later."}]}"#)
    private let refusedToken = CannedHTTPResponse(statusCode: 401, body: #"{"errors":[{"status":"401","code":"NOT_AUTHORIZED"}]}"#)
    private let empty = CannedHTTPResponse(body: #"{"data":[]}"#)

    private func client(_ transport: FakeHTTPTransport) -> AppStoreConnectClient {
        var client = AppStoreConnectClient(credentials: credentials, transport: transport)
        client.readRetry = .immediate
        client.tokens = tokens
        return client
    }

    private func sentTokens(_ transport: FakeHTTPTransport) -> [String?] {
        transport.requests.map { $0.value(forHTTPHeaderField: "Authorization") }
    }

    // MARK: - The token

    @Test func requestsShareTheKeysToken() async throws {
        let transport = FakeHTTPTransport([empty, empty, CannedHTTPResponse(body: "{}")])
        let client = client(transport)
        _ = try await client.apps()
        _ = try await self.client(transport).apps()
        _ = try await client.send(PushRequest(method: .patch, path: "/v1/appStoreVersionLocalizations/1"))
        #expect(transport.requests.count == 3)
        #expect(Set(sentTokens(transport)).count == 1)
    }

    /// Apple's clock may say a kept token ran out: a read goes once more
    /// with a new one.
    @Test func aReadRefusedWithAKeptTokenGoesWithANewOne() async throws {
        let transport = FakeHTTPTransport([empty, refusedToken, empty])
        let client = client(transport)
        _ = try await client.apps()
        _ = try await client.apps()
        let sent = sentTokens(transport)
        #expect(sent.count == 3)
        #expect(sent[0] == sent[1])
        #expect(sent[2] != sent[1])
    }

    @Test func aReadRefusedWithANewTokenIsTheKeys() async {
        let transport = FakeHTTPTransport([refusedToken, empty])
        await #expect(throws: AppStoreConnectError.unauthorized) { try await client(transport).apps() }
        #expect(transport.requests.count == 1)
    }

    @Test func aReadRefusedTwiceStops() async throws {
        let transport = FakeHTTPTransport([empty, refusedToken, refusedToken, empty])
        let client = client(transport)
        _ = try await client.apps()
        await #expect(throws: AppStoreConnectError.unauthorized) { try await client.apps() }
        #expect(transport.requests.count == 3)
    }

    // MARK: - Asked again

    /// Any read, not only Pricing's.
    @Test func aReadThatFailedOnAppleIsAskedAgain() async throws {
        let transport = FakeHTTPTransport([failure, failure, empty])
        #expect(try await client(transport).apps().isEmpty)
        #expect(transport.requests.count == 3)
    }

    @Test(arguments: [500, 502, 503, 401, 403, 409, 429])
    func aWriteGoesOnce(statusCode: Int) async throws {
        let refusal = CannedHTTPResponse(statusCode: statusCode, body: "{}")
        let transport = FakeHTTPTransport([empty, refusal, CannedHTTPResponse(body: "{}")])
        let client = client(transport)
        // So the write's token is a kept one.
        _ = try await client.apps()
        await #expect(throws: AppStoreConnectError.self) {
            try await client.send(PushRequest(method: .post, path: "/v1/customerReviewResponses"))
        }
        #expect(transport.requests.count(where: { $0.httpMethod == "POST" }) == 1)
    }

    @Test func aRefusedReadIsntAskedAgain() async {
        let transport = FakeHTTPTransport([CannedHTTPResponse(statusCode: 429, body: "{}"), empty])
        await #expect(throws: AppStoreConnectError.rateLimited) { try await client(transport).apps() }
        #expect(transport.requests.count == 1)
    }

    // MARK: - The person's own key

    /// An agreement to sign says nothing about the person's role: the page
    /// stays open.
    @MainActor
    @Test func onlyARoleRefusalClosesAPageForAnOwnKey() async {
        func isClosed(code: String) async -> Bool {
            var own = credentials
            own.kind = .individual
            let refusal = CannedHTTPResponse(statusCode: 403, body: #"{"errors":[{"status":"403","code":"\#(code)"}]}"#)
            let refusals = OwnKeyRefusals()
            var client = AppStoreConnectClient(credentials: own, transport: FakeHTTPTransport([refusal]))
            client.ownKeyRefusals = refusals
            client.tokens = tokens
            _ = try? await client.fetch("/v1/nominations")
            for _ in 0..<20 {
                await Task.yield()
            }
            return refusals.cannotRead(.nominations, appID: "42", keyID: own.keyID)
        }
        #expect(await isClosed(code: "FORBIDDEN_ERROR"))
        #expect(await !isClosed(code: "FORBIDDEN.REQUIRED_AGREEMENTS_MISSING_OR_EXPIRED"))
    }
}
