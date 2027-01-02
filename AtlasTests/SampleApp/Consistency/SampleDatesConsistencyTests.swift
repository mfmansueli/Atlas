//
//  SampleDatesConsistencyTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The Sample App makes sense on any day it's opened, also across a year's
/// end: what's ahead is ahead, what's past is past, and no name carries a year
/// or a season.
@MainActor
@Suite("Sample App · dates", .sampleStage)
struct SampleDatesConsistencyTests {
    private static let year = /\b20\d\d\b/
    /// Words of the boards' Winter Reflection Challenge, in its languages.
    private static let seasons = [
        "winter", "december", "dezember", "invierno", "diciembre", "inverno", "dicembre", "dezembro", "hiver", "décembre", "冬", "12月", "ديسمبر", "الشتاء",
    ]

    private func events(_ sample: SampleWorkspace) async throws -> [InAppEvent] {
        try await sample.services.inAppEvents.events(for: sample.app)
    }

    @Test(arguments: SampleOpening.days)
    func noEventNamesAYearOrASeason(day: Date) async throws {
        let sample = SampleOpening.workspace(on: day)
        defer { SampleStage.close() }
        let events = try await events(sample)
        let written = events.flatMap(\.localizations).flatMap { [$0.name, $0.shortDescription, $0.longDescription] }
        let suggested = SampleInAppEventsData.suggestions.flatMap { [$0.name, $0.shortDescription, $0.longDescription] }
        let nominations = try await sample.services.nominations.nominations(for: sample.app).filter { $0.state != .archived }
        let nominated = nominations.flatMap { [$0.content.name, $0.content.description, $0.content.notes] + $0.eventNames.values }
        for text in events.map(\.referenceName) + written + suggested + nominated {
            #expect(!text.contains(Self.year), "\(text)")
            #expect(!Self.seasons.contains { text.lowercased().contains($0) }, "\(text)")
        }
    }

    @Test(arguments: SampleOpening.days)
    func draftEventsAreAheadAndPastOnesAreOver(day: Date) async throws {
        let sample = SampleOpening.workspace(on: day)
        defer { SampleStage.close() }
        for event in try await events(sample) {
            let schedule = try #require(event.schedule)
            let (start, end) = try (#require(schedule.eventStart), #require(schedule.eventEnd))
            #expect(start < end, "\(event.referenceName)")
            if event.state == .past {
                #expect(end < day, "\(event.referenceName)")
            } else {
                #expect(try #require(schedule.publishStart) > day, "\(event.referenceName)")
                #expect(start > day, "\(event.referenceName)")
            }
        }
    }

    /// "31-Day Reflection" lasts 31 days, and its nomination has its name and
    /// days.
    @Test(arguments: SampleOpening.days)
    func theReflectionsNominationIsAboutTheEvent(day: Date) async throws {
        let sample = SampleOpening.workspace(on: day)
        defer { SampleStage.close() }
        let event = try #require(await events(sample).first { $0.id == SampleInAppEventsData.winterID })
        let (start, end) = try (#require(event.schedule?.eventStart), #require(event.schedule?.eventEnd))
        #expect(Calendar.gmtGregorian.dateComponents([.day], from: start, to: end).day == 30, "The first and the last day count")

        let nominations = try await sample.services.nominations.nominations(for: sample.app)
        let nomination = try #require(nominations.first { $0.id == SampleNominationsData.winterID })
        #expect(nomination.content.eventIDs == [event.id])
        #expect(nomination.eventNames == [event.id: event.referenceName])
        #expect(nomination.content.name == event.localization("en-US")?.name)
        #expect(nomination.content.publishStart == start)
        #expect(nomination.content.publishEnd == end)
    }

    @Test(arguments: SampleOpening.days)
    func activityAndTheNumbersArePast(day: Date) {
        let sample = SampleOpening.workspace(on: day)
        defer { SampleStage.close() }
        let records = sample.history.records
        #expect(!records.isEmpty)
        #expect(records.allSatisfy { $0.date < day })
        #expect(records == records.sorted { $0.date > $1.date }, "Newest first")
        let texts = records.filter { record in record.pushed.contains { $0.section == .storePage } }
        #expect(!texts.isEmpty)
        #expect(texts.allSatisfy { $0.date > SampleReviewsData.releaseDay }, "They're 1.4's: 1.3 was out")

        let facts = sample.analytics.archive(for: sample.app.id).facts
        #expect(facts.map(\.day).max() == AnalyticsDay(day).adding(-2), "Apple's numbers are two days old")
        #expect(SampleReviewsData.archive.reviews.allSatisfy { $0.date <= day })
    }

    @Test(arguments: SampleOpening.days)
    func theYearIsTodays(day: Date) async throws {
        let sample = SampleOpening.workspace(on: day)
        defer { SampleStage.close() }
        let year = Calendar.gmtGregorian.component(.year, from: day)
        let content = try await sample.services.appInformation.content(for: sample.app, versionID: nil)
        #expect(content.general.copyright.contains("\(year)"))
        #expect(SampleOffers.annual.allSatisfy { !$0.name.contains(Self.year) && !$0.eligibility.contains(Self.year) })
    }
}
