//
//  SuggestionWriter.swift
//  Atlas
//

import Foundation

/// Who writes the person's suggestions (README-DS §27.1): their assistant,
/// an API key, or Apple's model on this Mac. The same three rows in the
/// first run's second step and in Settings → AI Assistants.
enum SuggestionWriter: String, CaseIterable, Identifiable, Sendable {
    case assistant
    case apiKey
    case apple

    var id: String { rawValue }

    var title: String {
        switch self {
        case .assistant: String(localized: "Your assistant")
        case .apiKey: String(localized: "An API key")
        case .apple: AppleModelSource.title
        }
    }

    /// Under the title while choosing.
    var detail: String {
        switch self {
        case .assistant:
            String(
                localized: "Claude Code, Claude for Mac, Cursor or another one, on the plan you already have.",
                comment: "kind:description · who writes your suggestions: your assistant"
            )
        case .apiKey:
            String(
                localized: "Atlas asks the provider from this Mac. You pay for what you use.",
                comment: "kind:description · who writes your suggestions: an API key"
            )
        case .apple:
            String(
                localized: "Review replies, summaries and short texts. No key, and nothing leaves this Mac.",
                comment: "kind:description · who writes your suggestions: Apple’s model"
            )
        }
    }

    /// What Apple's model leaves to the other two.
    static var appleLimits: String {
        String(
            localized: "Keywords, prices, screenshots and changes to the app need an assistant or an API key.",
            comment: "kind:description · what Apple’s model doesn’t do"
        )
    }

    // MARK: - The person's choice

    /// Who they chose; nil for nobody yet, when only Atlas's own checks run
    /// (what "Built-in only" was: nothing starts writing for them).
    @MainActor
    static func current(translation: TranslationPreferences, apple: AppleModelCenter) -> SuggestionWriter? {
        switch translation.provider {
        case .assistant: .assistant
        case .aiProvider: .apiKey
        case .appleTranslation: apple.isChosen ? .apple : nil
        }
    }

    /// Translations follow the choice, as they always did: Apple
    /// Translation while Apple's model writes.
    @MainActor
    func choose(translation: TranslationPreferences, apple: AppleModelCenter) {
        translation.provider = switch self {
        case .assistant: .assistant
        case .apiKey: .aiProvider
        case .apple: .appleTranslation
        }
        apple.isChosen = self == .apple
    }
}
