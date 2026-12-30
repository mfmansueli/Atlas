//
//  StoreSearchQueryTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the public search is asked: a word, a country and the kind of app,
/// and nothing else.
@Suite("StoreSearchQuery")
struct StoreSearchQueryTests {
    @Test func theAddressHasTheWordAndTheCountryOnly() throws {
        let url = try #require(StoreSearchQuery(" Mood ", country: "us").url)
        #expect(url.absoluteString == "https://itunes.apple.com/search?term=mood&country=us&entity=software&limit=10")
    }

    @Test func aWordIsWrittenSafely() throws {
        let url = try #require(StoreSearchQuery("c++ & r&b", country: "GB", kind: .mac).url)
        #expect(url.absoluteString.contains("term=c%2B%2B%20%26%20r%26b&"), "\(url)")
        #expect(url.absoluteString.contains("entity=desktopSoftware"))
        #expect(StoreSearchFixtures.term(of: url) == "c++ & r&b")
    }

    @Test func caseAndSpacesDontMakeAnotherQuestion() {
        #expect(StoreSearchQuery("Self Care ", country: "us") == StoreSearchQuery("self care", country: "US"))
        #expect(StoreSearchQuery("mood", country: "US") != StoreSearchQuery("mood", country: "GB"))
    }

    @Test func aMacAppsWordsAreLookedUpAmongMacApps() {
        #expect(StoreSearchKind(platform: "MAC_OS") == .mac)
        #expect(StoreSearchKind(platform: "IOS") == .iPhone)
        #expect(StoreSearchKind(platform: nil) == .iPhone)
    }
}
