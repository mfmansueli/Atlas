//
//  CampaignLinkStoreTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Links and provider numbers on this Mac.
@MainActor
@Suite("Campaign links · the store")
struct CampaignLinkStoreTests {
    private let app = StoreApp(id: "6450000001", name: "Lumen Journal", bundleID: "com.northpier.lumen")
    private let northpier = CampaignLinkAccount(id: "issuer-1", name: "Northpier Studio")
    private let brightline = CampaignLinkAccount(id: "issuer-2", name: "Brightline Apps")

    @Test func theProviderNumberBelongsToTheAccount() {
        let store = CampaignLinkStore()
        store.setProviderNumber("118834", for: northpier)
        #expect(store.providerNumber(for: northpier) == "118834")
        #expect(store.providerNumber(for: brightline) == nil)
        #expect(store.providerNumber(for: nil) == nil)
        store.setProviderNumber(nil, for: northpier)
        #expect(store.providerNumber(for: northpier) == nil)
    }

    @Test func oneNameOneLink() {
        let store = CampaignLinkStore()
        let page = CampaignLinkPage(id: "p1", name: "Private diary")
        store.add(name: "Instagram bio ", page: page, for: app)
        let again = store.add(name: "instagram BIO", page: nil, for: app)
        #expect(again.name == "Instagram bio")
        #expect(again.page == page)
        #expect(store.links(for: app.id).links.count == 1)
    }

    @Test func removingHidesItAndUndoBringsItBack() {
        let store = CampaignLinkStore()
        let link = store.add(name: "Podcast", page: nil, for: app)
        store.remove(named: "Podcast", for: app.id)
        #expect(store.links(for: app.id).links.isEmpty)
        #expect(store.links(for: app.id).hidden == ["podcast"])
        store.restore(link, named: "Podcast", for: app.id)
        #expect(store.links(for: app.id).links == [link])
        #expect(store.links(for: app.id).hidden.isEmpty)
        // Making it again after a removal shows it again too.
        store.remove(named: "Podcast", for: app.id)
        store.add(name: "Podcast", page: nil, for: app)
        #expect(store.links(for: app.id).hidden.isEmpty)
    }

    @Test func aSuggestionReplacesTheOneWithItsName() {
        let store = CampaignLinkStore()
        store.suggest(CampaignLinkSuggestion(name: "Reddit", why: "First.", client: "Claude Code"), for: app)
        store.suggest(CampaignLinkSuggestion(name: "reddit", why: "Second.", client: "Claude Code"), for: app)
        let suggestions = store.links(for: app.id).suggestions
        #expect(suggestions.map(\.why) == ["Second."])
        store.removeSuggestion(suggestions[0].id, for: app.id)
        #expect(store.links(for: app.id).isEmpty)
        store.restoreSuggestion(suggestions[0], for: app.id)
        #expect(store.links(for: app.id).suggestions == suggestions)
    }

    @Test func itIsKeptOnThisMac() {
        let folder = FileManager.default.temporaryDirectory.appending(path: "CampaignLinks-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let store = CampaignLinkStore(directory: folder)
        store.now = { Date(timeIntervalSince1970: 1_800_000_000) }
        store.setProviderNumber("118834", for: northpier)
        store.add(name: "Podcast", page: CampaignLinkPage(id: "p1", name: "Private diary"), for: app)
        let again = CampaignLinkStore(directory: folder)
        #expect(again.file == store.file)
        #expect(again.links(for: app.id).appName == "Lumen Journal")
        #expect(FileManager.default.fileExists(atPath: CampaignLinkStore.location(in: folder).path()))
    }

    /// The tests' host never touches the person's own links.
    @Test func theSharedStoreStaysInMemoryInTests() {
        #expect(UnitTestHost.isRunning)
        #expect(!CampaignLinkStore.shared.keepsOnDisk)
    }

    @Test func everyKeyOfATeamSharesTheAccount() throws {
        let first = TestKeys.credentials(keyID: "2X9R4HXF34", teamName: "Northpier Studio")
        let session = AppSession(store: FakeCredentialsStore(stored: [first]))
        let account = try #require(session.campaignLinkAccount)
        #expect(account.id == first.issuerID)
        #expect(account.name == "Northpier Studio")
        #expect(AppSession(store: FakeCredentialsStore()).campaignLinkAccount == nil)
    }
}
