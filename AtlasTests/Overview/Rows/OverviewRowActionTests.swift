//
//  OverviewRowActionTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The menu bar opens the place a row's fix is made, never the change.
@Suite("Overview · row actions")
struct OverviewRowActionTests {
    @Test func blockersOpenWhereTheyreFixed() {
        #expect(OverviewRowAction.effect(for: .submitSheet) == .submitSheet)
        #expect(OverviewRowAction.effect(for: .reviewPush) == .reviewPush)
        #expect(OverviewRowAction.effect(for: .section(.storePage, .showLanguage("it"))) == .open(.storePage, .showLanguage("it")))
    }

    @Test func whatIsDoneOnTheOverviewOpensTheOverview() {
        #expect(OverviewRowAction.answerQuestions.destination(appID: "alba") == .section(.overview, appID: "alba"))
        #expect(OverviewRowAction.submitAgain.destination(appID: "alba") == .version(appID: "alba"))
        let link = OverviewLinkFix(OverviewTestSupport.privacyLinkRisk())
        #expect(link.map { OverviewRowAction.editLink($0).destination(appID: "alba") } == .section(.overview, appID: "alba"))
    }
}
