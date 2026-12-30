//
//  NominationLimitsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Apple's limits (App Store Connect Help, "Nominations template"): 60,
/// 1,000 and 500 characters, 10 apps, 25 In-App Events and 5 links.
@MainActor
@Suite("Nominations · Apple’s limits")
struct NominationLimitsTests {
    typealias Data = SampleNominationsData

    private func content(_ change: (inout NominationContent) -> Void) -> NominationContent {
        var content = Data.draft.content
        change(&content)
        return content
    }

    @Test(arguments: [(NominationField.name, 60), (.description, 1000), (.notes, 500)])
    func aTextIsCheckedToTheCharacter(field: NominationField, limit: Int) {
        func content(_ count: Int) -> NominationContent {
            let text = String(repeating: "a", count: count)
            return self.content { content in
                switch field {
                case .name: content.name = text
                case .description: content.description = text
                default: content.notes = text
                }
            }
        }
        #expect(content(limit).overLimit.isEmpty)
        #expect(content(limit + 1).overLimit == [field])
        #expect(!content(limit + 1).problems(now: Data.now).isEmpty)
    }

    @Test func listsAreCounted() {
        #expect(content { $0.materials = (1...5).map { "https://lumen.app/\($0)" } }.overLimit.isEmpty)
        #expect(content { $0.materials = (1...6).map { "https://lumen.app/\($0)" } }.limitProblem(.materials) == "Materials: 6. Apple takes 5 at most.")
        #expect(content { $0.eventIDs = (1...26).map(String.init) }.overLimit == [.events])
        #expect(content { $0.appIDs = (1...10).map(String.init) }.overLimit.isEmpty)
        #expect(content { $0.appIDs = (1...11).map(String.init) }.overLimit == [.apps])
    }

    @Test func theCountShowsTheLimitWhileTyping() {
        #expect(NominationTextField.count("", field: .name, isRequired: true) == "Required · up to 60 characters")
        #expect(NominationTextField.count("", field: .notes, isRequired: false) == "Up to 500 characters")
        #expect(NominationTextField.count("Lumen ", field: .name, isRequired: true) == "5 of 60 characters")
    }

    @Test func theDraftSaysWhatIsTooLong() {
        var draft = Data.draft
        draft.content.name = String(repeating: "a", count: 61)
        let need = NominationNeed(NominationNeed.Facts(nomination: draft, queued: [], isRefused: false, now: Data.now))
        #expect(need.text == "Over Apple’s limit: Name")
        #expect(need.tone == .warning)
    }

    @Test func atlassDescriptionFitsWholeSentences() throws {
        var draft = Data.draft
        draft.content.description = ""
        var context = Data.context
        let line = String(repeating: "long ", count: 90)
        context.version?.whatsNew = "• \(line)one\n• \(line)two\n• \(line)three"
        let text = try #require(NominationBuiltInSuggestion.suggestedDescription(for: draft, context: context)?.text)
        #expect(text.count <= 1000)
        #expect(text.hasSuffix("two."))
    }
}
