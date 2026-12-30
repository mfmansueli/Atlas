//
//  LiveAppleAdsServiceTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The live service over canned answers: one token for many questions, a
/// new one when Apple drops it, and each refusal read for what it is.
@Suite("LiveAppleAdsService")
struct LiveAppleAdsServiceTests {
    private typealias Answer = AppleAdsResponder.Answer
    private let connection = AppleAdsFixtures.connection()
    private let now = Date(timeIntervalSince1970: 1_798_000_000)

    private func service(_ answers: [String: [AppleAdsResponder.Answer]]) -> (LiveAppleAdsService, AppleAdsResponder) {
        let responder = AppleAdsResponder(answers)
        return (LiveAppleAdsService(send: responder.send, now: { [now] in now }), responder)
    }

    private func problem(_ answers: [String: [AppleAdsResponder.Answer]]) async -> AppleAdsError? {
        do throws(AppleAdsError) {
            _ = try await service(answers).0.popularity(of: ["mood"], in: "US", for: connection)
            return nil
        } catch {
            return error
        }
    }

    @Test func oneTokenAnswersManyQuestions() async throws {
        let (service, responder) = service(["token": [AppleAdsResponder.token], "query": [AppleAdsResponder.scores]])
        let first = try await service.popularity(of: ["mood"], in: "US", for: connection)
        #expect(first.scores == ["mood": 47])
        _ = try await service.popularity(of: ["mood"], in: "US", for: connection)
        #expect(responder.paths() == ["token", "query", "query"])
        #expect(responder.asked.last?.value(forHTTPHeaderField: "Authorization") == "Bearer first")
    }

    @Test func aTokenAppleDroppedIsReplacedOnce() async throws {
        let (service, responder) = service([
            "token": [AppleAdsResponder.token, AppleAdsResponder.otherToken],
            "query": [AppleAdsResponder.scores, Answer(status: 401), AppleAdsResponder.scores],
        ])
        _ = try await service.popularity(of: ["mood"], in: "US", for: connection)
        _ = try await service.popularity(of: ["mood"], in: "US", for: connection)
        #expect(responder.paths() == ["token", "query", "query", "token", "query"])
        #expect(responder.asked.last?.value(forHTTPHeaderField: "Authorization") == "Bearer second")
    }

    @Test func eachRefusalSaysWhatItIs() async {
        let token = [AppleAdsResponder.token]
        #expect(await problem(["token": [Answer(status: 400, body: #"{"error": "invalid_client"}"#)]]) == .refused(details: "HTTP 400 · invalid_client"))
        #expect(await problem(["token": token, "query": [Answer(status: 401)]]) == .refused(details: "HTTP 401"))
        #expect(await problem(["token": token, "query": [Answer(status: 403)]]) == .notAllowed(details: "HTTP 403"))
        #expect(await problem(["token": token, "query": [Answer(status: 400)]]) == .server(details: "HTTP 400"))
        #expect(await problem(["token": token, "query": [Answer(status: 503)]]) == .server(details: "HTTP 503"))
        #expect(await problem(["token": token, "query": [Answer(body: "<html>")]]) == .server(details: nil))
    }

    @Test func appleSaysHowLongToWait() async {
        let token = [AppleAdsResponder.token]
        #expect(await problem(["token": token, "query": [Answer(status: 429, headers: ["Retry-After": "12"])]]) == .tooMany(retryAfter: 12))
        #expect(await problem(["token": token, "query": [Answer(status: 429, headers: ["RateLimit-Reset": "30"])]]) == .tooMany(retryAfter: 30))
        #expect(await problem(["token": token, "query": [Answer(status: 429)]]) == .tooMany(retryAfter: nil))
    }

    @Test func noConnectionIsOffline() async {
        guard case .offline = await problem([:]) else {
            Issue.record("Expected offline")
            return
        }
    }

    @Test func theAccounts() async throws {
        let accounts = Answer(body: #"{"result": {"acls": [{"adAccount": {"id": 7, "name": "N"}}]}}"#)
        let (service, _) = service(["token": [AppleAdsResponder.token], "acls": [accounts]])
        #expect(try await service.accounts(for: connection.credentials) == [AppleAdsAccount(id: 7, name: "N")])
    }
}
