//
//  CampaignLinksReportTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Analytics → Links from Apple's detailed reports: the numbers, "Fewer
/// than 5", "Waiting for numbers", links made elsewhere, and never a 0.
@Suite("Analytics · campaign links")
struct CampaignLinksReportTests {
    private typealias Data = AnalyticsTestData

    private let app = StoreApp(id: AnalyticsTestData.appID, name: "Lumen", bundleID: "com.northpier.lumen")
    private let diary = CampaignLinkPage(id: "page-1", name: "Private diary")
    private let period = AnalyticsPeriod(ending: AnalyticsTestData.through, length: 28)

    private func fact(_ campaign: String, views: Int, downloads: Int, page: String = ProductPageNumbers.defaultPageName) -> EngagementFact {
        var fact = Data.fact(source: "Web Referrer", views: views, downloads: downloads)
        fact.page = page
        fact.campaign = campaign
        return fact
    }

    private func link(_ name: String, page: CampaignLinkPage? = nil, daysBefore: Int = 60) -> CampaignLink {
        CampaignLink(name: name, page: page, madeOn: Data.through.adding(-daysBefore).date.addingTimeInterval(43200))
    }

    private func report(
        _ links: AppCampaignLinks, facts: [EngagementFact], provider: String? = "118834", pages: [CampaignLinkPage] = []
    ) -> CampaignLinksReport {
        let dataset = AnalyticsDataset(
            appID: Data.appID, appName: "Lumen", engagement: [Data.fact(impressions: 9000, views: 900, downloads: 300), Data.fact(back: 40, impressions: 1)],
            pages: facts, events: [], subscribers: []
        )
        let table = BreakdownTable.make(dataset, dimension: .campaign, period: period, context: .empty)
        return .make(app: app, links: links, campaigns: table, settled: Data.through, provider: provider, pages: pages)
    }

    @Test func mostDownloadsFirstWithTheirRate() throws {
        let links = AppCampaignLinks(links: [link("Launch post"), link("Newsletter December"), link("Instagram bio", page: diary)])
        let report = report(links, facts: [
            fact("Newsletter December", views: 1204, downloads: 84), fact("Instagram bio", views: 512, downloads: 41, page: "Private diary"),
            fact("Launch post", views: 236, downloads: 12),
        ])
        #expect(report.rows.map(\.name) == ["Newsletter December", "Instagram bio", "Launch post"])
        #expect(report.rows.map(\.numbers.text) == ["84", "41", "12"])
        #expect(report.rows.map(\.opens) == ["Lumen’s page", "Private diary", "Lumen’s page"])
        #expect(report.downloads == 137)
        #expect(report.summary.text == "3 links · 137 downloads")
        #expect(report.note == nil)
        let first = try #require(report.rows.first)
        #expect(first.numbers.pageViews == 1204)
        #expect(first.caption?.contains("page views") == true)
        #expect(first.url?.absoluteString.contains("ct=Newsletter%20December") == true)
        #expect(report.rows[1].url?.absoluteString.contains("ppid=page-1") == true)
    }

    /// A made link the reports don't have: too few people, never 0.
    @Test func aLinkWithoutARowIsFewerThan5() throws {
        let row = try #require(report(AppCampaignLinks(links: [link("Podcast")]), facts: []).rows.first)
        #expect(row.numbers == .tooFew(pageViews: nil))
        #expect(row.numbers.text == "—")
        #expect(row.numbers.reason == "Fewer than 5")
        #expect(!row.spoken.contains("0"))
    }

    @Test func fewDownloadsAreFewerThan5EvenWithPageViews() throws {
        let report = report(AppCampaignLinks(links: [link("Podcast")]), facts: [fact("Podcast", views: 31, downloads: 3)])
        let row = try #require(report.rows.first)
        #expect(row.numbers == .tooFew(pageViews: 31))
        #expect(row.caption == "31 page views")
        #expect(report.note?.title == "Podcast has no number yet")
        #expect(report.summary.text == "1 link · no numbers yet")
    }

    @Test func aLinkMadeAfterTheNewestDayWaits() {
        let report = report(AppCampaignLinks(links: [link("Newsletter", daysBefore: -2)]), facts: [])
        #expect(report.rows.first?.numbers == .waiting)
        #expect(report.rows.first?.numbers.reason == "Waiting for numbers")
        #expect(report.note == .tooEarly)
    }

    @Test func beforeAnyReportEveryLinkWaits() {
        let report = CampaignLinksReport.make(app: app, links: AppCampaignLinks(links: [link("Newsletter")]), campaigns: nil, settled: nil, provider: "118834")
        #expect(report.rows.first?.numbers == .waiting)
    }

    @Test func aCampaignMadeElsewhereIsListedAndSaysSo() {
        let facts = [
            fact("spring_ig", views: 396, downloads: 118, page: "Prompts"), fact("tiktok_launch", views: 940, downloads: 57),
            fact("old_page", views: 80, downloads: 9, page: "Gone"),
        ]
        let report = report(AppCampaignLinks(), facts: facts, pages: [CampaignLinkPage(id: "page-2", name: "Prompts")])
        #expect(report.rows.map(\.name) == ["spring_ig", "tiktok_launch", "old_page"])
        #expect(report.rows.allSatisfy { !$0.isMadeInAtlas && $0.caption?.hasPrefix("Not made in Atlas") == true })
        #expect(report.rows[0].url?.absoluteString.contains("ppid=page-2") == true)
        #expect(report.rows[1].url != nil)
        // Atlas can't tell which page this one opens, so it can't be copied.
        #expect(report.rows[2].url == nil)
        #expect(report.rows[2].opens == "Gone")
    }

    @Test func aNameWithPercentSignsInTheReportsIsTheSameLink() {
        let report = report(AppCampaignLinks(links: [link("Newsletter December")]), facts: [fact("Newsletter%20December", views: 100, downloads: 10)])
        #expect(report.rows.count == 1)
        #expect(report.rows.first?.numbers.downloads == 10)
    }

    @Test func aNameTakenOffTheListStaysOff() {
        var links = AppCampaignLinks()
        links.hidden = ["spring_ig"]
        #expect(report(links, facts: [fact("spring_ig", views: 396, downloads: 118)]).rows.isEmpty)
    }

    @Test func theStripSaysWhatToDo() {
        #expect(CampaignLinksReport().summary.text == "Set up once")
        #expect(CampaignLinksReport(hasProviderNumber: true).summary.text == "No links yet")
        let suggested = CampaignLinksReport(suggested: 2, hasProviderNumber: true).summary
        #expect(suggested.text == "2 suggested")
        #expect(suggested.tone == .ai)
    }

    @Test func withoutTheProviderNumberNothingCanBeCopied() {
        let report = report(AppCampaignLinks(links: [link("Podcast")]), facts: [], provider: nil)
        #expect(report.rows.first?.url == nil)
        #expect(!report.hasProviderNumber)
    }
}
