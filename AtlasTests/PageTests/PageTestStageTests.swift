//
//  PageTestStageTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the page shows for the app's test, how the people are split, and
/// its days.
@Suite("Page test · stage, people and days")
struct PageTestStageTests {
    private typealias Fixtures = PageTestFixtures

    private func stage(_ test: PageTestAtApple?, closed: String? = nil) -> PageTestStage {
        PageTestStage(test, closed: closed, today: Fixtures.today)
    }

    @Test(arguments: ["PREPARE_FOR_SUBMISSION", "READY_FOR_REVIEW", "WAITING_FOR_REVIEW", "IN_REVIEW", "ACCEPTED", "REJECTED"])
    func aTestThatIsntRunningWaits(state: String) {
        #expect(stage(Fixtures.running(state: state)) == .waiting(Fixtures.running(state: state)))
    }

    @Test func aRunningTestShowsWhoeverMadeIt() {
        #expect(stage(Fixtures.running()) == .running(Fixtures.running()))
    }

    @Test func aStoppedTestLeavesThePageFree() {
        #expect(stage(nil) == .preparing)
        #expect(stage(Fixtures.running(state: "STOPPED")) == .preparing)
    }

    @Test func aUsedVersionShowsUntilTheNextTest() {
        let used = Fixtures.used()
        #expect(stage(used) == .used(used, used.versions[1]))
        #expect(stage(used, closed: "exp-1") == .preparing)
        #expect(stage(Fixtures.used(daysAgo: 31)) == .preparing)
    }

    /// Any test that isn't over is the one shown; a Mac app's isn't.
    @Test func oneTestIsInTheWay() {
        let over = ProductPageExperiment(id: "old", platform: "IOS", state: "COMPLETED", endDate: Fixtures.today)
        let running = ProductPageExperiment(id: "now", platform: "IOS", state: "APPROVED")
        let mac = ProductPageExperiment(id: "mac", platform: "MAC_OS", state: "APPROVED")
        #expect(PageTestReader.current(among: [mac, over, running])?.id == "now")
        #expect(PageTestReader.current(among: [mac, over])?.id == "old")
        #expect(PageTestReader.current(among: [mac]) == nil)
    }

    @Test func theAppsFirstLanguageLeads() {
        #expect(PageTestReader.ordered(["de-DE", "en-US", "ja"], first: "en-US") == ["en-US", "de-DE", "ja"])
        #expect(PageTestReader.ordered(["de-DE", "ja"], first: "en-US") == ["de-DE", "ja"])
    }

    // MARK: - People

    @Test func thePeopleInTheTestAreSplitBetweenItsVersions() {
        let two = PageTestShare(traffic: 50, versions: 2)
        #expect(two.page == 50)
        #expect(two.version == 25)
        #expect(PageTestShare.text(two.version) == "25%")
        #expect(PageTestShare.number(two.version) == "25")
        let three = PageTestShare(traffic: 50, versions: 3)
        #expect(three.page + 3 * three.version == 100)
        #expect(PageTestShare(traffic: 50, versions: 0).page == 100, "Without a version everyone sees the page")
    }

    // MARK: - Days

    @Test func itCountsDaysFromTheOneItStarted() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        let days = PageTestDays(start: Fixtures.today.addingTimeInterval(-11 * 86400), calendar: calendar)
        #expect(days.day(on: days.start) == 1)
        #expect(days.day(on: Fixtures.today) == 12)
        #expect(calendar.dateComponents([.day], from: days.start, to: days.end).day == 90)
    }
}
