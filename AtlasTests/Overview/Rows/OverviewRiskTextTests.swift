//
//  OverviewRiskTextTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// README-DS §19: an App Review risk as a row, with the fix Atlas can make
/// right there.
@Suite("Overview · risk rows")
struct OverviewRiskTextTests {
    private typealias Support = OverviewTestSupport

    private func text(primaryNamesVersion: Bool = true) -> OverviewRiskText {
        OverviewRiskText(
            version: "1.2.2", checkedAt: Support.now, primaryLocale: "en-US", primaryNamesVersion: primaryNamesVersion, appName: "Alba"
        )
    }

    @Test func anOldVersionInWhatsNewIsFixedInEveryLanguageAtOnce() throws {
        let risk = Support.whatsNewRisk()
        let row = text().row(risk)
        let detail = try #require(row.detail)
        #expect(row.id == "risk.\(risk.id)")
        #expect(row.title == "What’s New has the wrong version")
        #expect(row.line == "3 languages still say 1.2.1")
        #expect(detail.why == "English (U.S.) says 1.2.2, but 3 other languages still say 1.2.1.")
        #expect(["German", "French", "Italian"].allSatisfy { detail.more?.contains($0) == true })
        #expect(detail.actionTitle == "Fix All 3")
        #expect(detail.action == .effect(.fixWhatsNewVersion(old: "1.2.1", new: "1.2.2", locales: ["de-DE", "fr-FR", "it"], riskID: risk.id)))
        #expect(!detail.canPutOff)
        #expect(text(primaryNamesVersion: false).row(risk).detail?.why == "This update is 1.2.2. Apple reads What’s New as what changed in it.")
        #expect(text().row(Support.whatsNewRisk(["it"])).detail?.actionTitle == "Fix It")
    }

    @Test func aBrokenLinkOpensTheLinkSheet() throws {
        let row = text().row(Support.privacyLinkRisk())
        let detail = try #require(row.detail)
        #expect(row.title == "The Privacy Policy link doesn’t open")
        #expect(row.line == "Apple opens it during review")
        #expect(detail.actionTitle == "Edit Link…")
        guard case let .editLink(link) = detail.action else {
            Issue.record("the action isn't the link sheet")
            return
        }
        #expect(link.url == "https://alba.example/privacy")
        #expect(link.field == .privacyPolicyURL)
        #expect(link.locales == ["en-US", "de-DE"])
        #expect(detail.source?.text == "Found by Atlas · \(HowSure.notVerySure.word)")
    }

    @Test func aSupportLinkOnlyMissingElsewhereIsForLater() {
        let risk = Support.risk(.links, "supportURL.missing", level: .likely, locales: ["de-DE", "it"])
        #expect(OverviewRiskText.isSupportToCopy(risk, primary: "en-US"))
        #expect(!OverviewRiskText.isInTheWay(risk, primary: "en-US"))
        let row = text().row(risk, canPutOff: true)
        #expect(row.title == "Add the support link in 2 languages")
        #expect(row.line == "English (U.S.) already has it")
        #expect(row.detail?.action == .effect(.copyPrimaryField(.supportURL, locales: ["de-DE", "it"])))
        #expect(row.detail?.canPutOff == true)
        let everywhere = Support.risk(.links, "supportURL.missing", level: .likely, locales: ["en-US", "it"])
        #expect(OverviewRiskText.isInTheWay(everywhere, primary: "en-US"), "without it in the primary language there's nothing to copy")
    }

    @Test func whatsOnlyWorthALookIsntInTheWay() {
        #expect(!OverviewRiskText.isInTheWay(Support.risk(.storeTexts, "a", level: .check), primary: "en-US"))
        #expect(OverviewRiskText.isInTheWay(Support.risk(.storeTexts, "a", level: .likely), primary: "en-US"))
        #expect(OverviewRiskText.isInTheWay(Support.risk(.storeTexts, "a", level: .blocksReview), primary: "en-US"))
    }

    @Test func anyOtherRiskSaysWhereAndCanBePutOff() {
        let row = text().row(Support.risk(.storeTexts, "description.de-DE", locales: ["de-DE"], foundBy: "Claude Code"))
        #expect(row.title == "A risk")
        #expect(row.line == "Place · de-DE")
        #expect(row.detail?.next == "What to do.")
        #expect(row.detail?.canPutOff == true, "Atlas can't fix it here, so a false alarm mustn't stay")
        #expect(row.detail?.source?.text == "Suggested by Claude Code · \(HowSure.sure.word)")
    }

    @Test func theFixedRowSaysHowManyLanguages() {
        let row = OverviewRiskText.whatsNewFixed(riskID: "whatsNew:whatsNew.otherVersion", version: "1.2.2", count: 11)
        #expect(row.title == "What’s New says 1.2.2 in every language")
        #expect(row.line == "Fixed in 11 languages")
        #expect(row.accessibilityText == "What’s New says 1.2.2 in every language. Fixed in 11 languages. Done")
        #expect(row.isStatic)
    }
}
