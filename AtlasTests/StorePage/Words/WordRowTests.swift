//
//  WordRowTests.swift
//  AtlasTests
//

import Testing
@testable import Atlas

/// The table's rows: their order, and what VoiceOver says.
@Suite("Words table rows")
struct WordRowTests {
    private func row(_ word: String, _ score: AppleAdsScore, _ reading: WordReading = .reading) -> WordRow {
        WordRow(word: word, reading: reading, score: score)
    }

    @Test func byPopularityWithTheOnesWithoutLast() {
        let rows = [row("self care", .none), row("mood", .value(47)), row("new", .unread), row("diary", .value(58)), row("calm", .value(47))]
        #expect(WordRow.byPopularity(rows).map(\.word) == ["diary", "mood", "calm", "self care", "new"])
    }

    @Test func aRowIsReadWhole() {
        let facts = WordFacts(word: "mood", answer: StoreSearchFixtures.answer([(name: "Moodline", ratings: 2000), (name: "Pages", ratings: 4)]))
        let counted = "1 of 2 apps with \(AnalyticsText.thousand) ratings or more, 1 with the word in the name."
        #expect(WordRowSpeech.text(for: row("mood", .value(47), .read(facts)), hasPopularity: true) == "Popularity 47 of 100. \(counted)")
        #expect(WordRowSpeech.text(for: row("mood", .value(47), .read(facts)), hasPopularity: false) == counted)
        #expect(WordRowSpeech.text(for: row("mood", .none, .waiting), hasPopularity: true) == "No popularity score. Waiting for its turn.")
    }

    @Test func thePauseSaysHowManyAreLeftAndThatTheyComeAlone() {
        let refused = WordsPause(isRefused: true, done: 8, total: 11)
        #expect(refused.title == "Apple’s search asked for a pause")
        #expect(refused.text == "8 of 11 words are done. The other 3 come in about a minute, on their own.")
        #expect(WordsPause(isRefused: true, done: 10, total: 11).text.contains("The last one comes in about a minute"))
        #expect(WordsPause(isRefused: false, done: 2, total: 30).text.contains("The other 28 come in a few minutes"))
        #expect(WordsPause(isRefused: false, done: 2, total: 30).title != refused.title, "Apple asked for nothing")
    }
}
