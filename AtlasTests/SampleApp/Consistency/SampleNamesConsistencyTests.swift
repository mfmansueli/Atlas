//
//  SampleNamesConsistencyTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the Sample App's pages have in common is the same on each: what's
/// sold, the support address, the languages, the stars and the tags.
@MainActor
@Suite("Sample App · one app", .sampleStage)
struct SampleNamesConsistencyTests {
    private let lumen = SampleApps.AppID.lumen

    // MARK: - Subscriptions

    @Test func everySectionSellsWhatPricingHas() async throws {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let catalog = try await sample.services.pricing.catalog(for: sample.app)
        let names = Set(catalog.subscriptions.map(\.name))
        #expect(names == [SampleFacts.monthly, SampleFacts.annual])

        let sales = sample.analytics.sales
        #expect(Set(sales.events.filter { $0.appID == lumen }.map(\.subscription)) == names)
        #expect(Set(sales.active.filter { $0.appID == lumen }.map(\.subscription)) == names)
        let reports = sample.analytics.reports(for: lumen)
        for kind in AppleReportKind.allCases where kind.dimensions.contains(.subscription) {
            let named = Set(reports.records(kind).map { $0[.subscription] }).subtracting([""])
            #expect(named.isSubset(of: names), "\(kind.rawValue)")
        }

        let purchases = try await sample.services.release.review(for: sample.app, platform: nil).purchases
        #expect(!purchases.isEmpty)
        for purchase in purchases {
            let product = catalog.products.first { $0.name == purchase.name }
            let price = try #require(product?.basePriceText, "\(purchase.name) is in Submit, not in Pricing")
            #expect(purchase.price?.contains(price) == true)
        }
    }

    /// The offers Apple's reports count are ones Pricing lists.
    @Test func theReportsNamePricingsOffers() async throws {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        var offers: [String] = []
        for product in try await sample.services.pricing.catalog(for: sample.app).subscriptions {
            offers += try await sample.services.pricing.offers(for: product).map(\.name)
        }
        let records = sample.analytics.reports(for: lumen).records(.subscriptionEvents)
        let named = Set(records.filter { $0[.offerType] != "Free Trial" }.map { $0[.offerName] }).subtracting([""])
        #expect(!named.isEmpty)
        for name in named {
            #expect(offers.contains { $0.hasPrefix(name) }, "\(name)")
        }
    }

    // MARK: - Reviews

    private var replies: [String] {
        let archive = SampleReviewsData.archive
        return archive.reviews.compactMap { $0.reply?.text } + archive.suggestions.values.map(\.text) + archive.themes.flatMap(\.replies).map(\.text)
    }

    @Test func noReviewNamesAnotherSubscription() {
        SampleStage.open(on: SampleOpening.newYear)
        defer { SampleStage.close() }
        let reviews = SampleReviewsData.archive.reviews.flatMap { [$0.title, $0.body] }
        #expect((reviews + replies).filter { $0.contains(/Lumen Pro\b/) }.isEmpty)
    }

    @Test func everyReplyGivesTheSameAddress() throws {
        SampleStage.open(on: SampleOpening.newYear)
        defer { SampleStage.close() }
        let addresses = Set(replies.flatMap { text in text.matches(of: /[a-z.]+@[a-z-]+(?:\.[a-z]+)+/).map { String($0.output) } })
        #expect(addresses == [SampleFacts.supportEmail])
        let support = try #require(StorePageSampleData.urls[.supportURL].flatMap(URL.init(string:))?.host())
        #expect(SampleFacts.supportEmail.hasSuffix("@\(support)"))
        #expect(SampleFacts.website("").contains(support))
    }

    /// 4.7 from 5.2K is the United States'; 4.6 from 12,840 is everyone's.
    @Test func theWorldsStarsAreTheCountriesTogether() {
        let storefronts = SampleReviewsData.storefronts
        let count = storefronts.reduce(0) { $0 + $1.count }
        let stars = storefronts.reduce(0) { $0 + $1.average * Double($1.count) }
        #expect(count == 12840)
        #expect((stars / Double(count) * 10).rounded() / 10 == 4.6)
        let ratings = SampleReviewsData.ratings(in: Set(storefronts.map(\.country)))
        #expect(ratings.counts.values.reduce(0, +) == count)
        #expect(SampleReviewsData.writtenTotal < count)
    }

    // MARK: - Languages

    @Test func everySectionHasTheStorePagesLanguages() async throws {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let services = sample.services
        let page = try await Set(services.storePage.content(for: sample.app, versionID: nil).locales.map(\.code))
        #expect(page == Set(SampleFacts.languages))
        #expect(try await services.storePage.summary(for: sample.app).localeCount == page.count)

        let products = try await services.productPages.pages(for: sample.app)
        #expect(Set(products.defaultPage.locales) == page)
        #expect(Set(products.pages.flatMap(\.locales)).isSubset(of: page))

        let events = try await services.inAppEvents.events(for: sample.app)
        #expect(Set(events.flatMap(\.localizations).map(\.locale)).isSubset(of: page))
        #expect(Set(SampleInAppEventsData.locales) == page)
        let reflection = events.first { $0.id == SampleInAppEventsData.winterID }
        let suggested = SampleInAppEventsData.suggestions.map(\.locale)
        #expect(Set((reflection?.localizations.map(\.locale) ?? []) + suggested) == page, "Written or suggested in each")

        let nominations = try await services.nominations.nominations(for: sample.app)
        #expect(Set(nominations.flatMap(\.content.locales)).isSubset(of: page))
        #expect(Set(SampleNominationsData.locales) == page)

        #expect(Set(ScreenshotsSampleData.scope).union([ScreenshotsSampleData.handUploaded]) == page)
        #expect(Set(sample.history.records.compactMap(\.screenshots).flatMap(\.locales)).isSubset(of: page))
    }

    // MARK: - App Tags

    /// Each tag names something the English page talks about.
    @Test func theTagsFitThePage() async throws {
        let sample = SampleOpening.workspace()
        defer { SampleStage.close() }
        let content = try await sample.services.appInformation.appTags(for: sample.app, appInfoID: nil)
        let texts = try await sample.services.storePage.content(for: sample.app, versionID: nil).texts[.englishUS] ?? [:]
        let page = texts.values.joined(separator: " ").lowercased()
        #expect(!content.tags.isEmpty)
        for tag in content.tags {
            #expect(tag.name.lowercased().split(separator: " ").contains { page.contains($0.prefix(6)) }, "\(tag.name)")
        }
    }

    /// The Sample App has no product page test and no such reviews to cite.
    @Test func suggestedPagesCiteWhatTheSampleHas() {
        SampleStage.open(on: SampleOpening.newYear)
        defer { SampleStage.close() }
        let approved = Set(SampleProductPagesData.approvedKeywords["en-US"] ?? [])
        let used = Set(SampleProductPagesData.pages.flatMap { $0.editing?.localization("en-US")?.keywords ?? [] })
        for suggestion in SampleProductPagesData.pageSuggestions {
            let cited = suggestion.keywords["en-US"]?.first ?? ""
            #expect(suggestion.reason.localizedCaseInsensitiveContains("“\(cited)”"), "\(suggestion.name)")
            #expect(approved.contains(cited))
            #expect(!used.contains(cited))
        }
    }
}
