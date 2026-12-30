//
//  AgeRatingDeadlineTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Apple's date for Shared Location and Dating and Relationships: which
/// questions it covers, and words that stay true after it.
@Suite("Age rating · Apple’s date")
struct AgeRatingDeadlineTests {
    static func day(_ month: Int, _ day: Int, _ year: Int = 2027, hour: Int = 9) -> Date {
        Calendar.gregorianHere.date(from: DateComponents(year: year, month: month, day: day, hour: hour)) ?? .now
    }

    private let before = day(12, 30, 2026)
    /// The day as this Mac writes it: "January 12" or "12 January".
    private let lastDay = AgeRatingDeadline.lastDay().formatted(.dateTime.month(.wide).day())
    private let shortDay = AgeRatingDeadline.lastDay().formatted(.dateTime.month(.abbreviated).day())

    @Test func onlyTheTwoQuestionsCount() throws {
        let deadline = try #require(AgeRatingDeadline(unanswered: [.socialMedia, .sharedLocation, .datingAndRelationships], now: before))
        #expect(deadline.open == [.datingAndRelationships, .sharedLocation])
        #expect(AgeRatingDeadline(unanswered: [.socialMedia, .socialMediaAgeRestricted], now: before) == nil)
        #expect(AgeRatingDeadline(unanswered: [], now: before) == nil)
        #expect(AgeRatingDeadline(unanswered: nil, now: before) == nil, "nothing was read yet")
    }

    @Test func theLastDayIsStillInTime() throws {
        let last = try #require(AgeRatingDeadline(unanswered: [.sharedLocation], now: Self.day(1, 12, hour: 23)))
        #expect(!last.isPast)
        let next = try #require(AgeRatingDeadline(unanswered: [.sharedLocation], now: Self.day(1, 13, hour: 0)))
        #expect(next.isPast)
    }

    @Test func beforeItTheWordsNameTheDay() throws {
        let deadline = try #require(AgeRatingDeadline(unanswered: AgeRatingDeadline.questions, now: before))
        #expect(deadline.title == "Answer 2 age rating questions by \(lastDay)")
        #expect(deadline.rowLine == "2 questions, due by \(lastDay)")
        #expect(deadline.rowLine(ofAll: 5) == "5 questions, 2 due by \(lastDay)")
        #expect(deadline.rowLine(ofAll: 2) == deadline.rowLine)
        #expect(deadline.badgeText == "2 answers due by \(lastDay)")
        #expect(deadline.cardStatus == "2 due by \(shortDay)")
        #expect(deadline.liveSentence == "Everyone gets it now. Apple needs 2 answers by \(lastDay).")
    }

    @Test func afterItTheyStayTrue() throws {
        let deadline = try #require(AgeRatingDeadline(unanswered: [.sharedLocation], now: Self.day(2, 1)))
        #expect(deadline.title == "Answer Apple’s age rating question")
        #expect(deadline.rowLine == "1 question, due since \(lastDay)")
        #expect(deadline.badgeText == "1 answer due since \(lastDay)")
        #expect(deadline.needsLine == "Apple needed this by \(lastDay)")
        #expect(!deadline.liveSentence.contains(lastDay))
        let later = try #require(AgeRatingDeadline(unanswered: [.sharedLocation], now: Self.day(3, 1, 2028)))
        #expect(later.day == AgeRatingDeadline.lastDay().formatted(.dateTime.month(.wide).day().year()))
    }

    /// README-DS §9: a title of 8 words, a why of 110 characters.
    @Test(arguments: [day(12, 30, 2026), day(6, 1, 2028)])
    func theWordsFit(_ now: Date) throws {
        for open in [[AgeRatingQuestion.sharedLocation], AgeRatingDeadline.questions] {
            let deadline = try #require(AgeRatingDeadline(unanswered: open, now: now))
            #expect(deadline.title.split(separator: " ").count <= 8)
            #expect(deadline.why.count <= 110)
        }
    }

    @Test func assistantsReadTheDay() {
        let deadline = AgeRatingDeadline(unanswered: [.sharedLocation], now: before)
        #expect(deadline?.mcpJSON == ["questions": ["sharedLocation"], "by": "2027-01-12", "isPast": false])
    }
}
