//
//  AppleShortTextsWriting.swift
//  Atlas
//

import Foundation

/// A page whose short texts Apple's model can write (Store Page: the
/// promotional text in each language that has a description to write from).
@MainActor
protocol AppleShortTextsWriting: AnyObject {
    /// One per language; empty until the page has loaded, or when none can
    /// change.
    func appleShortTexts() -> [AppleShortTextRequest]

    /// Checks each text like an edit, adds those that pass as suggestions
    /// from `client`, and returns how many were new.
    func addGeneratedSuggestions(_ items: [KeyAssistantSuggestionItem], client: String) -> Int
}
