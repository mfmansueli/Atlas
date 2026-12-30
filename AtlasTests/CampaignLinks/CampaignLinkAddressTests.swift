//
//  CampaignLinkAddressTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The address as Apple documents it, percent-encoded.
@Suite("Campaign links · addresses")
struct CampaignLinkAddressTests {
    @Test func itIsApplesAddress() {
        let url = CampaignLinkAddress.url(appID: "6478", provider: "118834", name: "Newsletter December")
        #expect(url?.absoluteString == "https://apps.apple.com/app/apple-store/id6478?pt=118834&ct=Newsletter%20December&mt=8")
    }

    @Test func aProductPageComesFirst() {
        let url = CampaignLinkAddress.url(appID: "6478", provider: "118834", name: "Bio", pageID: "5b7e0c2a-93d4")
        #expect(url?.absoluteString == "https://apps.apple.com/app/apple-store/id6478?ppid=5b7e0c2a-93d4&pt=118834&ct=Bio&mt=8")
    }

    @Test func signsThatMeanSomethingInAnAddressAreEncoded() throws {
        let url = try #require(CampaignLinkAddress.url(appID: "6478", provider: "118834", name: "A&B=C+D #1?"))
        #expect(url.absoluteString.contains("ct=A%26B%3DC%2BD%20%231%3F&mt=8"))
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        #expect(items.first { $0.name == "ct" }?.value == "A&B=C+D #1?")
        #expect(items.count == 3)
    }

    @Test func withoutANameOrANumberThereIsNoLink() {
        #expect(CampaignLinkAddress.url(appID: "6478", provider: nil, name: "Bio") == nil)
        #expect(CampaignLinkAddress.url(appID: "6478", provider: "", name: "Bio") == nil)
        #expect(CampaignLinkAddress.url(appID: "6478", provider: "118834", name: "  ") == nil)
        #expect(CampaignLinkAddress.url(appID: "6478", provider: "118834", name: "Boletín") == nil)
        #expect(CampaignLinkAddress.text(appID: "6478", provider: nil, name: "") == "https://apps.apple.com/app/apple-store/id6478?pt=…&ct=…&mt=8")
    }
}
