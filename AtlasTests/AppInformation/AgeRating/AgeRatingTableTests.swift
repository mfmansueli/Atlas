//
//  AgeRatingTableTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// Every row of Apple's "Age ratings values and definitions" (App Store
/// Connect Help, read December 30, 2026), written down here on its own:
/// each answer alone gives the row's rating, globally and in Brazil, Korea
/// and Vietnam; Australia lists only what differs.
@Suite("Age rating · Apple's tables")
struct AgeRatingTableTests {
    /// A row: its rating and the answers Apple lists under it.
    struct Case: Sendable, CustomTestStringConvertible {
        let region: AgeRatingRegion?
        let title: String
        let answers: [(AgeRatingQuestion, AgeRatingAnswer)]

        init(
            _ region: AgeRatingRegion?,
            _ title: String,
            infrequent: [AgeRatingQuestion],
            frequent: [AgeRatingQuestion],
            yes: [AgeRatingQuestion]
        ) {
            self.region = region
            self.title = title
            answers = infrequent.map { ($0, .infrequent) } + frequent.map { ($0, .frequent) } + yes.map { ($0, .affirmative) }
        }

        var testDescription: String { "\(region?.rawValue ?? "global") \(title)" }
    }

    static let rows: [Case] = [
        Case(
            nil, "4+",
            infrequent: [.contests],
            frequent: [],
            yes: [.parentalControls, .ageAssurance, .userGeneratedContent, .messaging, .sharedLocation, .advertising]
        ),
        Case(nil, "9+", infrequent: [.profanity, .horror, .matureThemes, .cartoonViolence, .weapons], frequent: [], yes: [.wellness, .lootBoxes]),
        Case(
            nil, "13+",
            infrequent: [.substances, .medical, .sexualContent, .realisticViolence, .simulatedGambling],
            frequent: [.profanity, .horror, .cartoonViolence, .weapons, .contests],
            yes: [.socialMedia]
        ),
        Case(nil, "16+", infrequent: [], frequent: [.medical, .matureThemes], yes: [.webAccess]),
        Case(
            nil, "18+",
            infrequent: [],
            frequent: [.substances, .sexualContent, .realisticViolence, .simulatedGambling],
            yes: [.datingAndRelationships, .gambling]
        ),
        Case(nil, "Unrated", infrequent: [.graphicSexualContent, .graphicViolence], frequent: [.graphicSexualContent, .graphicViolence], yes: []),
        Case(.australia, "16+", infrequent: [], frequent: [], yes: [.lootBoxes]),
        Case(.australia, "R 18+", infrequent: [.simulatedGambling], frequent: [], yes: []),
        Case(.brazil, "AL", infrequent: [], frequent: [], yes: [.parentalControls, .ageAssurance]),
        Case(.brazil, "A6", infrequent: [.cartoonViolence, .contests], frequent: [], yes: [.userGeneratedContent]),
        Case(.brazil, "A10", infrequent: [.profanity, .horror, .weapons], frequent: [], yes: [.wellness]),
        Case(
            .brazil, "A12",
            infrequent: [.medical, .matureThemes, .sexualContent, .realisticViolence, .simulatedGambling],
            frequent: [.profanity, .cartoonViolence, .weapons],
            yes: [.advertising, .messaging]
        ),
        Case(.brazil, "A14", infrequent: [.substances], frequent: [.horror], yes: []),
        Case(
            .brazil, "A16",
            infrequent: [],
            frequent: [.substances, .medical],
            yes: [.webAccess, .socialMedia, .socialMediaAgeRestricted, .sharedLocation]
        ),
        Case(
            .brazil, "A18",
            infrequent: [],
            frequent: [.matureThemes, .sexualContent, .realisticViolence, .simulatedGambling],
            yes: [.datingAndRelationships, .gambling, .lootBoxes]
        ),
        Case(
            .korea, "All",
            infrequent: [.horror, .cartoonViolence, .weapons, .contests],
            frequent: [],
            yes: [.parentalControls, .ageAssurance, .userGeneratedContent, .messaging, .sharedLocation, .advertising, .wellness, .lootBoxes]
        ),
        Case(
            .korea, "12+",
            infrequent: [.profanity, .substances, .medical, .matureThemes, .sexualContent, .realisticViolence, .simulatedGambling],
            frequent: [.profanity, .horror, .matureThemes, .cartoonViolence, .weapons],
            yes: []
        ),
        Case(.korea, "15+", infrequent: [], frequent: [.medical], yes: [.webAccess, .socialMedia, .socialMediaAgeRestricted]),
        Case(
            .korea, "19+",
            infrequent: [],
            frequent: [.substances, .sexualContent, .realisticViolence, .simulatedGambling],
            yes: [.datingAndRelationships]
        ),
        Case(
            .vietnam, "00+",
            infrequent: [.contests],
            frequent: [],
            yes: [.parentalControls, .ageAssurance, .userGeneratedContent, .messaging, .sharedLocation, .advertising]
        ),
        Case(
            .vietnam, "12+",
            infrequent: [.profanity, .horror, .substances, .medical, .matureThemes, .sexualContent, .cartoonViolence, .weapons],
            frequent: [.profanity, .horror, .cartoonViolence, .contests],
            yes: [.wellness, .lootBoxes]
        ),
        Case(
            .vietnam, "16+",
            infrequent: [.realisticViolence, .simulatedGambling],
            frequent: [.medical, .matureThemes, .weapons],
            yes: [.webAccess, .socialMedia, .socialMediaAgeRestricted]
        ),
        Case(
            .vietnam, "18+",
            infrequent: [],
            frequent: [.substances, .sexualContent, .realisticViolence, .simulatedGambling],
            yes: [.datingAndRelationships, .gambling]
        ),
    ]

    @Test(arguments: rows)
    func eachAnswerAloneGivesItsRow(_ row: Case) {
        for (question, answer) in row.answers {
            let preview = AgeRatingCalculator.preview(for: AgeRatingAnswers([question: answer]))
            let shown = row.region.map { preview.title(in: $0) } ?? preview.calculated.title
            #expect(shown == row.title, "\(question) \(answer)")
        }
    }

    /// Nothing answered is each table's lowest row.
    @Test func nothingPresentIsTheLowestRating() {
        let preview = AgeRatingCalculator.preview(for: AgeRatingAnswers())
        #expect(preview.calculated == .fourPlus)
        #expect(preview.effective == .fourPlus)
        #expect(AgeRatingRegion.allCases.map { preview.title(in: $0) } == ["4+", "AL", "All", "00+"])
    }

    /// The test's copy and the app's list the same answers: a row added to
    /// one of them fails here.
    @Test func theTablesListNothingElse() {
        for region in [nil] + AgeRatingRegion.allCases.map(Optional.some) {
            let table = region?.table ?? .global
            let expected = Self.rows.filter { $0.region == region }
            #expect(table.rows.map(\.title) == expected.map(\.title))
            for (row, copy) in zip(table.rows, expected) {
                #expect(Set(row.entries) == Set(copy.answers.map { AgeRatingTable.Entry(question: $0.0, answer: $0.1) }), "\(copy.testDescription)")
            }
        }
    }

    /// Korea's table leaves real-money gambling out, Brazil's and Korea's
    /// frequent contests: they count as their global rating's row.
    @Test func whatATableLeavesOutFollowsTheGlobalRating() {
        let gambling = AgeRatingCalculator.preview(for: AgeRatingAnswers([.gambling: .affirmative]))
        #expect(gambling.title(in: .korea) == "19+")
        let contests = AgeRatingCalculator.preview(for: AgeRatingAnswers([.contests: .frequent]))
        #expect(contests.title(in: .korea) == "12+")
        #expect(contests.title(in: .brazil) == "A14")
    }
}
