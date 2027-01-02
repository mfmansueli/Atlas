//
//  SampleAnalyticsConsistencyTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The Sample App's numbers derive from one another: its product pages add up
/// to the app, its finding, its reports and Pricing say what Analytics counts.
@MainActor
@Suite("Sample App · one set of numbers", .sampleStage)
struct SampleAnalyticsConsistencyTests {
    private let lumen = SampleApps.AppID.lumen

    private func sum(_ facts: [EngagementFact], _ count: KeyPath<EngagementFact, Int>) -> Int {
        facts.reduce(0) { $0 + $1[keyPath: count] }
    }

    private func sold(_ kind: SubscriptionEventKind, in sales: SalesArchive) -> Int {
        sales.events
            .filter { $0.appID == lumen && $0.kind == kind && SampleReportsStory.window.contains($0.day) }
            .reduce(0) { $0 + $1.quantity }
    }

    // MARK: - Product pages

    @Test func theProductPagesAddUpToTheApp() {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let archive = sample.analytics.archive(for: lumen)
        let window = SampleReportsStory.window
        let app = archive.facts.filter { window.contains($0.day) }
        let pages = archive.pageFacts.filter { window.contains($0.day) }
        let notCustom = [ProductPageNumbers.defaultPageName, SampleProductPageFacts.noPage]
        let custom = pages.filter { !notCustom.contains($0.page) }
        let counts: [(String, KeyPath<EngagementFact, Int>)] = [
            ("impressions", \.impressions), ("page views", \.pageViews), ("downloads", \.downloads), ("without a page", \.downloadsWithoutPage),
        ]
        for (name, count) in counts {
            #expect(sum(pages, count) == sum(app, count), "\(name)")
            #expect(pages.allSatisfy { $0[keyPath: count] >= 0 }, "\(name)")
        }
        for (name, count) in counts.dropLast() {
            #expect(sum(custom, count) > 0, "\(name)")
            #expect(sum(custom, count) < sum(app, count) / 2, "Most people see the default page: \(name)")
        }
    }

    /// Every page with numbers is one Product Pages lists.
    @Test func theNumbersAreOfThePagesThere() {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let known = Set(SampleProductPagesData.pages.map(\.name) + [ProductPageNumbers.defaultPageName, SampleProductPageFacts.noPage])
        #expect(Set(sample.analytics.archive(for: lumen).pageFacts.map(\.page)).isSubset(of: known))
        let reports = sample.analytics.reports(for: lumen)
        for kind in AppleReportKind.allCases where kind.dimensions.contains(.page) {
            #expect(Set(reports.records(kind).map { $0[.page] }).subtracting([""]).isSubset(of: known), "\(kind.rawValue)")
        }
    }

    @Test func theFactsArePossible() {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let facts = sample.analytics.archive(for: lumen).facts
        #expect(facts.allSatisfy { $0.downloadsWithoutPage <= $0.downloads })
        for source in ["App Store Search", "App Store Browse"] {
            let own = facts.filter { $0.source == source }
            #expect(!own.isEmpty)
            #expect(sum(own, \.pageViews) <= sum(own, \.impressions), "\(source)")
        }
    }

    // MARK: - The finding

    @Test func theFindingSaysWhatTheFactsSay() throws {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let finding = try #require(sample.analytics.findings(for: lumen).fromAssistants.first)
        let facts = sample.analytics.archive(for: lumen).facts
        let recent = facts.filter { SampleReportsStory.window.contains($0.day) }
        let search = recent.filter { $0.source == "App Store Search" }
        let share = Double(sum(search, \.impressions)) / Double(sum(recent, \.impressions))
        let tapThrough = Double(sum(search, \.pageViews)) / Double(sum(search, \.impressions))
        #expect(finding.title.contains(AnalyticsText.wholePercent(share)))
        #expect(finding.title.contains(AnalyticsText.percent(tapThrough)))

        let changed = AnalyticsDay(SampleAnalyticsData.newScreenshotsDay)
        let numbers = SampleSearchNumbers(facts, through: SampleAnalyticsData.through, changedOn: changed)
        #expect(numbers.since < numbers.before, "It says tap-through fell")
        let pushed = sample.history.records.filter { $0.screenshots != nil }.map { AnalyticsDay($0.date) }
        #expect(pushed == [changed], "Activity has the screenshots it names, on that day")
    }

    /// What Atlas finds by itself in the sample: tap-through fell alike in
    /// every source and country, and Germany downloads less. No step is at
    /// zero and no source or country is blamed alone.
    @Test func atlasFindsTheSamplesOwnStory() async throws {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let context = await AnalyticsContextLoader(services: sample.services).pricing(for: sample.app, into: AnalyticsContext())
        let dataset = sample.analytics.dataset(for: sample.app, sellsSubscriptions: true)
        let findings = FindingRules.findings(dataset, context: context, now: SampleAnalyticsData.today)
        let step = try #require(findings.first { $0.id == "step.pageViews" })
        #expect(step.size?.unit == .downloads)
        #expect(step.why.hasPrefix("Search and browse show"), "No country is named")
        #expect(findings.contains { $0.id == "territory.downloads.DE" && $0.size?.unit == .downloads })
        #expect(!findings.contains { $0.id.hasPrefix(FindingRules.zeroPrefix) || $0.id.hasPrefix("impressions.") })
        #expect(FunnelReport.make(dataset, days: 28)?.channelMix == nil)
        // The largest first, after a version that breaks.
        let sizes = findings.filter { !$0.id.hasPrefix(FindingRules.stabilityPrefix) }.map { $0.gain ?? 0 }
        #expect(sizes == sizes.sorted(by: >))
        #expect(findings.allSatisfy { $0.size == nil || $0.numbers.last == $0.size?.number })
    }

    // MARK: - Apple's reports

    @Test func theReportsCountTheSalesSubscribers() {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let sales = sample.analytics.sales
        let records = sample.analytics.reports(for: lumen).records(.subscriptionEvents).within(SampleReportsStory.window)
        func reported(_ name: String) -> Int { records.filter { $0[.subType] == name }.total() }
        #expect(sold(.trialStart, in: sales) > 0)
        #expect(reported("Free Trial Starts") == sold(.trialStart, in: sales))
        #expect(reported("Full Price from Free Trial") == sold(.paidFromTrial, in: sales))
        #expect(reported("Full Price from Paid Offer") == sold(.paidFromOffer, in: sales))
    }

    @Test func theReportsHaveTheSalesActiveSubscribers() {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let sales = sample.analytics.sales
        let story = SampleReportsStory.sampleApp(archive: sample.analytics.archive(for: lumen), sales: sales)
        let last = sales.active.filter { $0.appID == lumen }.map(\.day).max()
        for plan in story.plans {
            let paid = sales.active.filter { $0.appID == lumen && $0.day == last && $0.subscription == plan.name }.reduce(0) { $0 + $1.paid }
            #expect(paid > 0)
            #expect(plan.renewing + plan.ending == paid, "\(plan.name)")
        }
    }

    @Test func noPageHasMoreInstallsThanDownloads() {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let window = SampleReportsStory.window
        let installs = sample.analytics.reports(for: lumen).records(.installs).within(window).filter { $0[.event] == "Install" }
        let pages = sample.analytics.archive(for: lumen).pageFacts.filter { window.contains($0.day) }
        #expect(installs.total() > 0)
        #expect(installs.total() <= sum(pages, \.downloads))
        for page in Set(installs.map { $0[.page] }).subtracting([""]) {
            #expect(installs.filter { $0[.page] == page }.total() <= sum(pages.filter { $0.page == page }, \.downloads), "\(page)")
        }
    }

    /// 1.3 has no sessions, installs or reviews from before its release, and
    /// 1.4 isn't out.
    @Test func noVersionIsUsedBeforeItCameOut() {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let released = AnalyticsDay(SampleReviewsData.releaseDay)
        let reports = sample.analytics.reports(for: lumen)
        for kind in AppleReportKind.allCases where kind.dimensions.contains(.appVersion) {
            let records = reports.records(kind)
            #expect(Set(records.map { $0[.appVersion] }) == [SampleFacts.previousVersion, SampleFacts.liveVersion], "\(kind.rawValue)")
            #expect(!records.contains { $0[.appVersion] == SampleFacts.liveVersion && $0.day < released }, "\(kind.rawValue)")
        }
        let reviews = SampleReviewsData.archive.reviews
        #expect(!reviews.contains { $0.version == SampleFacts.liveVersion && $0.date < SampleReviewsData.releaseDay })
        #expect(Set(reviews.map(\.version)).isSubset(of: [SampleFacts.previousVersion, SampleFacts.liveVersion]))
    }

    // MARK: - Pricing

    @Test func pricingsResultsReadAnalyticsSales() async throws {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let input = try #require(await sample.services.pricing.salesInput(for: sample.app))
        let sales = sample.analytics.sales
        #expect(input.engagement == sample.analytics.archive(for: lumen).facts)
        #expect(!input.events.isEmpty)
        #expect(input.events == sales.events.filter { $0.appID == lumen })
        #expect(input.active == sales.active.filter { $0.appID == lumen })
        #expect(input.salesState == sample.analytics.salesState)
    }

    /// Pricing shows a retention message in use: Analytics knows it, and
    /// Apple's report counts that one.
    @Test func theRetentionMessageInUseIsTheOneCounted() async throws {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let context = await AnalyticsContextLoader(services: sample.services).pricing(for: sample.app, into: AnalyticsContext())
        #expect(context.liveRetentionMessages == 1)
        let messages = try await sample.services.retention.content(for: sample.app, subscriptions: []).messages
        let counted = Set(sample.analytics.reports(for: lumen).records(.retention).map { $0[.messageID] }).subtracting([""])
        #expect(counted == Set(messages.map(\.id)))
    }
}
