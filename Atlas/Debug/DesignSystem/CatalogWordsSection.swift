//
//  CatalogWordsSection.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Check Words' parts (README-DS §25, §36): the chips in their six states,
/// the table with and without a score, Apple's ideas, and the notes. The words and the counts
/// are made up; a click only chooses.
struct CatalogWordsSection: View {
    @State private var chosen = "mood"

    private static let rows = [
        WordRow(word: "mood", reading: reading("mood"), score: .value(47)),
        WordRow(word: "memories", reading: reading("memories"), score: .value(29)),
        WordRow(word: "self care", reading: reading("self care"), score: .none),
        WordRow(word: "planner", reading: .waiting, score: .reading),
        WordRow(word: "journal", reading: .failed, score: .unread),
    ]

    var body: some View {
        CatalogSection(
            title: "Check Words",
            note: "Says what was counted and never judges a word. Apps are by number of ratings; Apple’s order isn’t shown anywhere."
        ) {
            VStack(alignment: .leading, spacing: Spacing.large) {
                FlowLayout(spacing: Metrics.wordChipSpacing) {
                    WordChip(word: "journal", state: .plain) {}
                    WordChip(word: "mood", state: .chosen) {}
                    WordChip(word: "memories", state: .suggestedOut) {}
                    WordChip(word: "prompts", state: .suggestedIn) {}
                    WordChip(word: "calm", state: .suggestedInShown) {}
                    WordChip(word: "notebook", state: .added) {}
                    WordAddChip {}
                }
                VStack(alignment: .leading, spacing: 0) {
                    WordTableHeader(showsWord: true, hasPopularity: true)
                    ForEach(Self.rows) { row in
                        WordTableRow(row: row, hasPopularity: true, isSelected: row.word == chosen) { chosen = row.word }
                    }
                }
                .padding(.horizontal, Spacing.small)
                ideas
                HStack(alignment: .top, spacing: Metrics.wordCardSpacing) {
                    WordsNote(
                        title: "Apple’s search asked for a pause",
                        text: "8 of 11 words are done. The other 3 come in about a minute, on their own."
                    )
                    WordsNote(title: "The popularity score didn’t come", text: "Apple Ads no longer accepts this key.", needsPerson: true) {
                        Button("Connect Again…") {}.secondaryButton()
                    }
                }
            }
        }
    }

    private var ideas: some View {
        VStack(alignment: .leading, spacing: 0) {
            IdeaTableHeader(name: "Word")
            IdeaTableRow(title: "journal", score: .value(62), speech: "journal") { IdeaStateText(text: "In your field") }
            IdeaTableRow(title: "mood tracker", caption: "You have “mood”", score: .value(54), speech: "mood tracker") {
                Button("Add “tracker”") {}.secondaryButton()
            }
            IdeaTableRow(title: "entries", score: .none, speech: "entries") { MakeRoomButton {} }
        }
        .padding(.horizontal, Spacing.small)
    }

    private static func reading(_ word: String) -> WordReading {
        let counts = KeywordsSampleData.word(word, in: "US")
        let apps = (0..<StoreSearchQuery.appCount).map { index in
            StoreSearchApp(
                id: index, name: index < counts.withWordInName ? word : "Quiet Pages",
                ratingCount: index < counts.withManyRatings ? WordFacts.manyRatings : 0
            )
        }
        return .read(WordFacts(word: word, answer: StoreSearchAnswer(apps: apps, date: .now)))
    }
}
#endif
