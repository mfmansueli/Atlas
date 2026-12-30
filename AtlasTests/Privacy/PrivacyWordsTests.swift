//
//  PrivacyWordsTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// What Settings says about data is what the app does.
@MainActor
@Suite("Privacy words")
struct PrivacyWordsTests {
    @Test func everyPlaceAtlasTalksToIsListed() {
        let all = PrivacyDestination.allCases.map(\.detail).joined(separator: "\n")
        let places = [
            "open.er-api.com", "itunes.apple.com", "api.ads.apple.com", "Apple’s servers", "support, marketing and privacy links",
            "server on this Mac", "this Mac",
        ]
        for place in places {
            #expect(all.contains(place), "\(place)")
        }
        #expect(PrivacyDestination.appStoreConnect.detail.contains("reply"))
        #expect(PrivacyDestination.assistant.detail.contains("Never a key"))
        #expect(PrivacyDestination.appleModel.detail.hasPrefix("Nothing."))
        #expect(PrivacyDestination.appStore.detail.contains("each word you check"))
        #expect(PrivacyDestination.appleAds.detail.contains("A word, a country and your Apple Ads account’s number"))
    }

    @Test func eachLineIsShort() {
        for destination in PrivacyDestination.allCases {
            #expect(destination.detail.count <= 110, "\(destination.rawValue)")
        }
    }

    @Test func activitySaysHowManyCallsItKeeps() {
        #expect(PrivacySettingsPane.activityCaption.contains("last 200 calls"))
        #expect(PrivacySettingsPane.activityCaption.contains("\(MCPServerController.logLimit)"))
    }

    @Test func reportsAreReadDailyOnlyWhenAtlasChecks() {
        #expect(GeneralSettingsPane.reportsNote(for: .onlyWhenAsked).contains("when you open it"))
        for interval in CheckInterval.allCases where interval.seconds != nil {
            #expect(GeneralSettingsPane.reportsNote(for: interval).contains("once a day"))
        }
    }

    /// Replies and submissions don't wait in Review & Push, and Help says so.
    @Test(arguments: ["what", "push"])
    func helpSaysWhatGoesOutByItself(article: String) throws {
        let article = try #require(HelpLibrary.shared.article(article))
        let text = String(describing: article)
        for words in ["Send Reply", "Submit", "Reply Automatically"] {
            #expect(text.contains(words), "\(words)")
        }
    }
}
