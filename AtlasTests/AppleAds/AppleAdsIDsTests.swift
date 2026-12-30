//
//  AppleAdsIDsTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The three IDs, one by one or pasted as the block Apple Ads shows.
@Suite("AppleAdsIDs")
struct AppleAdsIDsTests {
    @Test func theyreCompleteOnceAllThreeAreThere() {
        #expect(!AppleAdsIDs().isComplete)
        #expect(!AppleAdsIDs(clientID: "a", teamID: " \n", keyID: "c").isComplete)
        #expect(AppleAdsIDs(clientID: "a", teamID: "b", keyID: "c").isComplete)
        #expect(AppleAdsIDs(clientID: " a\n", teamID: "b ", keyID: "c").trimmed == AppleAdsIDs(clientID: "a", teamID: "b", keyID: "c"))
    }

    @Test(arguments: [
        "clientId SEARCHADS.1\nteamId SEARCHADS.2\nkeyId abc-3", "clientId: SEARCHADS.1, teamId: SEARCHADS.2, keyId: abc-3",
        "\"clientId\": \"SEARCHADS.1\", \"teamId\": \"SEARCHADS.2\", \"keyId\": \"abc-3\"",
    ])
    func aWholeBlockFillsTheThree(block: String) {
        #expect(AppleAdsIDs(block: block) == AppleAdsIDs(clientID: "SEARCHADS.1", teamID: "SEARCHADS.2", keyID: "abc-3"))
    }

    @Test func oneIDIsntABlock() {
        #expect(AppleAdsIDs(block: "SEARCHADS.27478e71") == nil)
        #expect(AppleAdsIDs(block: "clientId SEARCHADS.1 teamId") == nil)
    }
}
