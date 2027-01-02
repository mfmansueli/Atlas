//
//  AppleAdsStoreIdeasTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The ideas Atlas keeps in memory: each list once, gone with the
/// connection.
@MainActor
@Suite("AppleAdsStore ideas")
struct AppleAdsStoreIdeasTests {
    private let service = FakeAppleAdsService()

    @Test func eachListIsAskedForOnce() async throws {
        await service.set(ideas: ["notebook"])
        await service.set(phrases: ["mood tracker"])
        await service.set(list: [AppleAdsIdea(text: "recipes", popularity: 83)], for: .lifestyle)
        let store = try AppleAdsFixtures.connectedStore(service)
        #expect(store.ideas(for: "1", in: "US") == nil)
        for _ in 0..<2 {
            try await store.readIdeas(for: "1", in: "us")
            try await store.readPhrases(for: "1")
            try await store.readMostSearched(in: .lifestyle, country: "us")
        }
        #expect(await service.askedLists == [.words, .phrases, .category])
        #expect(store.ideas(for: "1", in: "US")?.map(\.text) == ["notebook"])
        #expect(store.phrases(for: "1")?.map(\.text) == ["mood tracker"])
        #expect(store.mostSearched(in: .lifestyle, country: "US")?.words.first?.popularity == 83)
        #expect(store.ideas(for: "1", in: "BR") == nil)
        #expect(store.ideas(for: "2", in: "US") == nil)

        store.disconnect()
        #expect(store.ideas(for: "1", in: "US") == nil)
        #expect(store.phrases(for: "1") == nil)
        #expect(store.mostSearched(in: .lifestyle, country: "US") == nil)
    }

    @Test func withoutAConnectionNothingIsAsked() async throws {
        let store = AppleAdsStore(secrets: InMemorySecretStore(), service: service)
        try await store.readIdeas(for: "1", in: "US")
        #expect(store.ideas(for: "1", in: "US") == nil)
        #expect(await service.askedLists.isEmpty)
    }

    /// An account that can't read ideas can still read scores.
    @Test(arguments: [(AppleAdsError.refused(details: nil), true), (.notAllowed(details: nil), false), (.server(details: nil), false)])
    func onlyARefusedKeyIsTheConnectionsProblem(error: AppleAdsError, isProblem: Bool) async throws {
        await service.set(listProblem: error, for: .words)
        let store = try AppleAdsFixtures.connectedStore(service)
        await #expect(throws: error) { try await store.readIdeas(for: "1", in: "US") }
        #expect((store.problem != nil) == isProblem)
    }
}
