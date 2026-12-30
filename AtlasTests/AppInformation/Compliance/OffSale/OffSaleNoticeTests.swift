//
//  OffSaleNoticeTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Why Apple keeps the app off sale in a country the person chose: one
/// notice per reason, the person's own first, in words people can act on.
@Suite("Off sale · reasons")
struct OffSaleNoticeTests {
    private typealias Support = ComplianceTestSupport

    private func notices(_ sold: [String: Set<String>], notSold: [String] = []) -> [OffSaleNotice] {
        OffSaleNotice.notices(in: Support.content(sold: sold, notSold: notSold))
    }

    @Test(arguments: [
        ("MISSING_RATING", OffSaleReason.missingRating), ("MISSING_GRN", .gameNumberMissing), ("UNVERIFIED_GRN", .gameNumberUnverified),
        ("BRAZIL_REQUIRED_TAX_ID", .brazilTaxForm), ("BRAZIL_GAMBLING_NOT_VERIFIED", .brazilBettingLicense), ("CANNOT_SELL", .unexplained),
        ("CANNOT_SELL_RESTRICTED_RATING", .ageRating), ("CANNOT_SELL_SEVENTEEN_PLUS_GAMES", .ageRating), ("CANNOT_SELL_NON_IOS_GAMES", .otherPlatformGames),
        ("CANNOT_SELL_FREQUENT_INTENSE_GAMBLING", .gambling), ("CANNOT_SELL_CASINO_WITHOUT_GRAC", .koreaClassification),
        ("CANNOT_SELL_SEXUAL_CONTENT_OR_NUDITY", .sexualContent), ("CANNOT_SELL_FREQUENT_INTENSE_VIOLENCE", .violence),
        ("CANNOT_SELL_FREQUENT_INTENSE", .frequentContent),
    ])
    func eachStatusHasItsReason(_ status: String, _ reason: OffSaleReason) {
        #expect(OffSaleReason(status: status) == reason)
    }

    /// On sale, waiting, or on a row of its own.
    @Test(arguments: ["AVAILABLE", "PROCESSING_TO_AVAILABLE", "TRADER_STATUS_NOT_PROVIDED", "ICP_NUMBER_MISSING"])
    func theOthersArentOne(_ status: String) {
        #expect(OffSaleReason(status: status) == nil)
    }

    @Test func aBareCannotSellIsntRepeatedNextToItsReason() {
        let found = notices(["BRA": ["CANNOT_SELL", "BRAZIL_REQUIRED_TAX_ID"], "QAT": ["CANNOT_SELL"]])
        #expect(found.map(\.reason) == [.brazilTaxForm, .unexplained])
        #expect(found.map(\.territoryIDs) == [["BRA"], ["QAT"]])
    }

    @Test func aCountryThePersonDoesntSellInIsntListed() {
        #expect(notices(["USA": ["AVAILABLE"]], notSold: ["CHN"]).isEmpty)
    }

    /// Vietnam's game license has its own row.
    @Test func vietnamsNumberIsLeftToItsRow() {
        let found = notices([ComplianceRegion.vietnam: ["MISSING_GRN"], ComplianceRegion.chinaMainland: ["MISSING_GRN"]])
        #expect(found == [OffSaleNotice(reason: .gameNumberMissing, territoryIDs: [ComplianceRegion.chinaMainland])])
        #expect(found.first?.isChinaGameNumber == true)
    }

    @Test func theTitleNamesUpToTwoCountries() {
        #expect(OffSaleNotice(reason: .brazilTaxForm, territoryIDs: ["BRA"]).title == "Not on sale in Brazil")
        #expect(OffSaleNotice(reason: .ageRating, territoryIDs: ["DZA", "QAT"]).title == "Not on sale in Algeria and Qatar")
        let three = OffSaleNotice(reason: .ageRating, territoryIDs: ["DZA", "KWT", "QAT"])
        #expect(three.title == "Not on sale in 3 countries")
        #expect(three.countryList == "Algeria, Kuwait, and Qatar")
        #expect(OffSaleNotice(reason: .ageRating, territoryIDs: ["DZA"]).countryList == nil)
    }

    /// README-DS §9: a why fits in 110 characters, with an ordinary name.
    @Test(arguments: OffSaleReason.allCases)
    func everyReasonIsShort(_ reason: OffSaleReason) {
        let why = OffSaleNotice(reason: reason, territoryIDs: ["CHN"]).why(appName: "Lumen Journal")
        #expect(why.count <= 110, "\(why)")
        #expect(why.hasSuffix("."))
    }

    @Test func theReportOfAnAppPutsWhatThePersonCanFixFirst() {
        let report = Support.report(Support.content(sold: [
            "QAT": ["CANNOT_SELL_RESTRICTED_RATING"], "BRA": ["BRAZIL_REQUIRED_TAX_ID"], "CHN": ["MISSING_GRN"], "USA": ["AVAILABLE"],
        ]))
        #expect(report.offSale.map(\.reason) == [.gameNumberMissing, .brazilTaxForm, .ageRating])
        #expect(report.offSale.map(\.reason.isYours) == [true, true, false])
        #expect(report.headline.contains("Not on sale in 3 countries"), "Every country counts, also where nothing can be done")
        #expect(report.canRecover)
    }

    @Test func aCountryAppleDoesntSellThereInAsksForNothing() {
        let report = Support.report(Support.content(sold: ["QAT": ["CANNOT_SELL_RESTRICTED_RATING"], "USA": ["AVAILABLE"]]))
        #expect(!report.canRecover)
        #expect(!report.status.contains("Not on sale"))
        #expect(report.headline.contains("Not on sale in 1 country"))
    }
}
