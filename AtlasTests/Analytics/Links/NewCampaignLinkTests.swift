//
//  NewCampaignLinkTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// New Link…: the address while typing, the page it opens, the provider
/// number asked once, and Copy Link.
@MainActor
@Suite("Analytics · New Link")
struct NewCampaignLinkTests {
    private let app = StoreApp(id: "0450000001", name: "Lumen", bundleID: "com.northpier.lumen")
    private let account = CampaignLinkAccount(id: "issuer-1", name: "Northpier Studio")
    private let store = CampaignLinkStore()
    private let diary = CampaignLinkPage(id: "page-1", name: "Private diary")

    private func model(provider: String? = "118834") -> CampaignLinksModel {
        store.setProviderNumber(provider, for: account)
        return CampaignLinksModel(app: app, store: store, account: account)
    }

    @Test func theAddressFollowsTheNameAndCopyKeepsIt() throws {
        let links = model()
        var copied: [String] = []
        links.copyText = { copied.append($0) }
        links.startNewLink()
        let link = try #require(links.newLink)
        #expect(!link.asksProviderNumber)
        #expect(link.url == nil)
        #expect(link.addressText.contains("ct=…"))
        link.name = "Newsletter December"
        #expect(link.counter == "19 / 30")
        #expect(link.problem == nil)
        #expect(link.copyLink())
        #expect(copied == ["https://apps.apple.com/app/apple-store/id0450000001?pt=118834&ct=Newsletter%20December&mt=8"])
        #expect(store.links(for: app.id).links.map(\.name) == ["Newsletter December"])
    }

    @Test func aProductPageIsInTheAddress() throws {
        let links = model()
        links.startNewLink(page: diary)
        let link = try #require(links.newLink)
        link.name = "Bio"
        #expect(link.page == diary)
        #expect(link.pages.map(\.page) == [diary])
        #expect(link.url?.absoluteString.contains("ppid=page-1&pt=118834") == true)
        link.pageID = nil
        #expect(link.page == nil)
        #expect(link.url?.absoluteString.contains("ppid") == false)
    }

    /// Same name, same link: the page stays the one it was made with.
    @Test func aNameThatIsTakenOpensItsLink() throws {
        let links = model()
        store.add(name: "Instagram bio", page: diary, for: app)
        links.startNewLink()
        let link = try #require(links.newLink)
        link.name = "instagram BIO"
        #expect(link.existing?.name == "Instagram bio")
        #expect(link.page == diary)
        #expect(link.url?.absoluteString.contains("ct=Instagram%20bio") == true)
        #expect(link.copyLink())
        #expect(store.links(for: app.id).links.count == 1)
    }

    @Test func theFirstTimeItAsksForTheNumberAndKeepsIt() throws {
        let links = model(provider: nil)
        links.startNewLink()
        let link = try #require(links.newLink)
        #expect(link.asksProviderNumber)
        link.name = "Podcast"
        #expect(!link.copyLink())
        #expect(store.links(for: app.id).links.isEmpty)
        link.providerText = "https://apps.apple.com/app/apple-store/id1?pt=118834&ct=a&mt=8"
        #expect(link.provider == "118834")
        #expect(link.copyLink())
        #expect(store.providerNumber(for: account) == "118834")
    }

    @Test func aLetterAppleDoesntTakeStopsIt() throws {
        let links = model()
        links.startNewLink()
        let link = try #require(links.newLink)
        link.name = "Boletín"
        #expect(link.problem != nil)
        #expect(!link.copyLink())
        #expect(store.links(for: app.id).links.isEmpty)
    }

    @Test func aSuggestionFillsItInAndLeavesOnceMade() throws {
        let links = model()
        let suggestion = CampaignLinkSuggestion(name: "Reddit AMA", page: diary, why: "34 people a week.", client: "Claude Code")
        store.suggest(suggestion, for: app)
        links.startNewLink(suggestion: suggestion)
        let link = try #require(links.newLink)
        #expect(link.name == "Reddit AMA")
        #expect(link.page == diary)
        // Nothing is made before Copy Link.
        #expect(store.links(for: app.id).links.isEmpty)
        #expect(link.copyLink())
        #expect(store.links(for: app.id).suggestions.isEmpty)
        #expect(store.links(for: app.id).links.count == 1)
    }

    @Test func onlyPagesWithAnAddressCanBeOpened() {
        let snapshot = SampleProductPagesData.pages
        let options = snapshot.compactMap { CampaignLinkPageOption($0) }
        #expect(!options.isEmpty)
        #expect(options.count == snapshot.count { !$0.isDraft && $0.url != nil })
    }

    @Test func pagesThatCantBeReadAreTriedAgain() async {
        let links = model()
        var tries = 0
        links.readPages = {
            tries += 1
            if tries == 1 { throw URLError(.notConnectedToInternet) }
            return []
        }
        await links.loadPages()
        #expect(links.pagesState == .failed)
        await links.loadPages()
        #expect(links.pagesState == .read)
        await links.loadPages()
        #expect(tries == 2)
    }
}
