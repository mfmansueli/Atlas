//
//  AppleWaitTextTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The words of a wait for Apple (README-DS §35).
@Suite("Apple's wait · words")
struct AppleWaitTextTests {
    /// 1 January 2027, 15:02 in Greenwich.
    private let began = Date(timeIntervalSince1970: 1_798_815_720)

    private func text(
        _ duration: TimeInterval, isEstimate: Bool = false, readAt: Date? = nil, section: AppWorkspaceSection = .reviews
    ) -> AppleWaitText {
        AppleWaitText(
            wait: AppleWait(from: began, until: began + duration, isEstimate: isEstimate), section: section, readAt: readAt,
            locale: Locale(identifier: "en_GB"), timeZone: .gmt
        )
    }

    @Test func aShortOneIsTheSameSentenceEverywhere() {
        let sentence = "Paused: Apple asked for fewer requests. Resumes in about a minute."
        #expect(text(60).sentence == sentence)
        #expect(text(60).status(isPageLoading: false) == sentence)
        #expect(text(60).status(isPageLoading: true) == "Reading reviews from Apple…")
        #expect(text(120).sentence == "Paused: Apple asked for fewer requests. Resumes in about 2 minutes.")
    }

    /// A push's pause starts the same way.
    @Test func aPushSaysTheSame() {
        let start = "Paused: Apple asked for fewer requests. Resumes"
        #expect(text(60).sentence.hasPrefix(start))
        #expect(RateLimitRefusals.shortPauseText(until: began).hasPrefix(start))
    }

    @Test func aLongOneSaysTheTimeAndFromWhenThePageIs() {
        let long = text(480, readAt: began - 1800)
        #expect(long.title == "Paused until 15:10")
        #expect(long.message == "This key used up its requests to Apple for the hour. You can keep working: these reviews are from 14:32.")
        #expect(long.status(isPageLoading: false) == "From 14:32 · updates at 15:10")
        #expect(long.resumes == "At 15:10, with the section you have open first.")
    }

    @Test func withoutTheTimeItWasReadItDoesntMakeOneUp() {
        #expect(text(480).message == "This key used up its requests to Apple for the hour. You can keep working.")
        #expect(text(480).status(isPageLoading: false) == "Updates at 15:10")
    }

    @Test func whatWasReadAnotherDayHasItsDay() {
        #expect(text(480, readAt: began - 24 * 3600).status(isPageLoading: false).contains("31 Dec"))
    }

    @Test func beforeTheFirstReadItSaysWhenItLoads() {
        #expect(text(480).emptyTitle == "Reviews load at 15:10")
        #expect(text(480).emptyMessage == "This key used up its requests to Apple for the hour. It goes on by itself, and what’s already here still works.")
        #expect(text(480).status(isPageLoading: true) == "Waiting for Apple until 15:10")
    }

    /// Apple counts a rolling hour: the end is worked out.
    @Test func anEstimateSaysAround() {
        let wait = text(480, isEstimate: true, readAt: began - 1800)
        #expect(wait.title == "Paused until around 15:10")
        #expect(wait.emptyTitle == "Reviews load at around 15:10")
        #expect(wait.status(isPageLoading: false) == "From 14:32 · updates at around 15:10")
        #expect(wait.resumes == "At around 15:10, with the section you have open first.")
    }

    @Test func voiceOverHearsWhatItWaitsFor() {
        let sentence = "Paused: Apple asked for fewer requests. Resumes in about a minute."
        #expect(text(60).spoken(loading: "Loading the reviews") == "Loading the reviews. \(sentence)")
        #expect(text(60).spoken(loading: nil) == "Updating. \(sentence)")
        #expect(text(60).spokenStatus(isPageLoading: false) == "Updating. \(sentence)")
        #expect(text(480).spoken(loading: nil) == "Paused until 15:10. You can keep working.")
        #expect(text(480).spoken(loading: "Loading the reviews").hasPrefix("Reviews load at 15:10. "))
    }

    /// Each section names what it reads; none is left with another's words.
    @Test func everySectionHasItsOwnWords() {
        let sections = AppWorkspaceSection.allCases
        let words = sections.map { AppleWaitSectionText(section: $0) }
        #expect(Set(words.map { $0.loads(at: "15:10") }).count == sections.count)
        #expect(Set(words.map(\.reading)).count == sections.count)
        #expect(Set(words.map { $0.message(from: "14:32") }).count == sections.count)
        for word in words {
            #expect(word.loads(at: "15:10").hasSuffix("15:10"))
            #expect(word.reading.hasPrefix("Reading ") && word.reading.hasSuffix("from Apple…"), "\(word.reading)")
            #expect(word.loading.hasPrefix("Loading "), "\(word.loading)")
            #expect(word.message(from: "14:32").contains("14:32"))
        }
    }
}
