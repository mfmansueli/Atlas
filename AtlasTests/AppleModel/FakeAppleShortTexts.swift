//
//  FakeAppleShortTexts.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// A page with a description in three languages, keeping what it was given.
@MainActor
final class FakeAppleShortTexts: AppleShortTextsWriting {
    var texts = [("en-US", "English (U.S.)"), ("de-DE", "German"), ("ja", "Japanese")].map { code, name in
        AppleShortTextRequest(
            localeCode: code, languageName: name, appName: "Lumen Journal", subtitle: "", description: "A private diary.", current: "", limit: 170
        )
    }

    /// How many of them were new to the page; nil counts all.
    var newOnes: Int?
    private(set) var added: [KeyAssistantSuggestionItem] = []
    private(set) var clients: [String] = []

    func appleShortTexts() -> [AppleShortTextRequest] { texts }

    func addGeneratedSuggestions(_ items: [KeyAssistantSuggestionItem], client: String) -> Int {
        added += items
        clients.append(client)
        return newOnes ?? items.count
    }
}
