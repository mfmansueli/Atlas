//
//  ScreenshotNewLanguagePlanTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Images in a language the App Store's version doesn't have: they're
/// planned for the next one when their page waits in Review & Push.
@MainActor
@Suite("Screenshots for a new language of the next version")
struct ScreenshotNewLanguagePlanTests {
    private typealias Fixtures = ScreenshotPushTestFixtures

    private func plan(version: ScreenshotsVersion = ScreenshotsTestFixtures.liveVersion, pages: [String: PendingChange.ID]) -> ScreenshotPushPlan {
        var input = Fixtures.input(context: Fixtures.context(version: version, missing: ["nl-NL"]))
        input.nextPages = pages
        return ScreenshotPushPlanner().plan(input)
    }

    @Test func theyWaitForTheVersionAndTheirPage() {
        let plan = plan(pages: ["nl-NL": "page.nl"])
        #expect(plan.items.count == 40)
        #expect(plan.missingLocalizations.isEmpty)
        let dutch = plan.groups.filter { $0.locale.code == "nl-NL" }
        #expect(!dutch.isEmpty)
        #expect(!dutch.contains { !$0.waitsForVersion || $0.waitsForPage != "page.nl" || $0.localizationID != nil || $0.liveSet != nil })
        #expect(!plan.groups.contains { $0.locale.code != "nl-NL" && $0.waitsForPage != nil })
        #expect(plan.nextVersion?.versionString == "1.4")
    }

    @Test func withoutThePageTheyreLeftOutAndSayHow() {
        let plan = plan(pages: [:])
        #expect(plan.items.count == 30)
        #expect(plan.missingLocalizations.count == 10)
        #expect(!plan.missingLocalizations.contains { !$0.goesWithPage })
    }

    /// App Store Connect has the next version: its pages aren't made with it.
    @Test func aVersionThatsThereTakesItsPagesFirst() {
        let plan = plan(version: ScreenshotsTestFixtures.editableVersion, pages: ["nl-NL": "page.nl"])
        #expect(plan.items.count == 30)
        #expect(!plan.missingLocalizations.contains { $0.goesWithPage })
        #expect(!plan.groups.contains { $0.waitsForPage != nil })
    }
}
#endif
