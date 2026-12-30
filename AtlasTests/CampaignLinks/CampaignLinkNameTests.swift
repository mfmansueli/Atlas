//
//  CampaignLinkNameTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Apple's rules for a campaign's name: 30 letters, digits, spaces and
/// some signs, with no space first or last.
@Suite("Campaign links · names")
struct CampaignLinkNameTests {
    @Test func typingStopsAt30AndDropsTheFirstSpace() {
        #expect(CampaignLinkName.typed("  Newsletter") == "Newsletter")
        #expect(CampaignLinkName.typed("Newsletter ") == "Newsletter ")
        #expect(CampaignLinkName.typed(String(repeating: "a", count: 40)).count == 30)
        #expect(CampaignLinkName.limit == 30)
    }

    @Test func theLinkGetsTheNameTrimmed() {
        #expect(CampaignLinkName.cleaned("  Instagram bio  ") == "Instagram bio")
        #expect(CampaignLinkName.cleaned("   ").isEmpty)
    }

    @Test func theMacsOwnQuotesAndDashesBecomePlain() {
        #expect(CampaignLinkName.typed("Sam’s “post” – 1") == "Sam's \"post\" - 1")
    }

    @Test func applesSignsAreFineAndOthersArent() {
        #expect(CampaignLinkName.problem("Post #2 [A/B] 50% & more?") == nil)
        #expect(CampaignLinkName.problem("") == nil)
        #expect(CampaignLinkName.refused(in: "Boletín") == "í")
        #expect(CampaignLinkName.problem("Boletín")?.contains("without accents") == true)
        #expect(CampaignLinkName.problem("Launch 🚀")?.contains("plain signs") == true)
        #expect(CampaignLinkName.problem("日記") != nil)
    }

    @Test func capitalsAndSpacesDontMakeAnotherLink() {
        #expect(CampaignLinkName.key(" Instagram Bio ") == CampaignLinkName.key("instagram bio"))
    }
}
