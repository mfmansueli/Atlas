//
//  WriterStepModel.swift
//  Atlas
//

import Foundation
import Observation

/// The first run's second step (README-DS §27.1): who writes the
/// suggestions. It opens on what was found: an assistant on this Mac, an
/// API key already set up, else Apple's model; Continue keeps the choice,
/// checking and saving a typed key first.
@MainActor
@Observable
final class WriterStepModel {
    var selection: SuggestionWriter {
        didSet { if selection != oldValue { errorText = nil } }
    }

    var vendor: AIProviderVendor = .anthropic {
        didSet { if vendor != oldValue { errorText = nil } }
    }

    var key = "" {
        didSet { if key != oldValue { errorText = nil } }
    }

    private(set) var isChecking = false
    /// Why the key can't be used.
    private(set) var errorText: String?

    /// "Claude Code", the first assistant found on this Mac.
    let foundAssistant: String?
    let apple: AppleModelCenter
    private let translation: TranslationPreferences
    private let keyAssistant: KeyAssistantController

    init(foundAssistant: String?, apple: AppleModelCenter, translation: TranslationPreferences, keyAssistant: KeyAssistantController) {
        self.foundAssistant = foundAssistant
        self.apple = apple
        self.translation = translation
        self.keyAssistant = keyAssistant
        selection = SuggestionWriter.current(translation: translation, apple: apple)
            ?? Self.first(foundAssistant: foundAssistant, hasKey: keyAssistant.isReady, apple: apple.state)
        if let configuration = keyAssistant.configuration { vendor = configuration.vendor }
    }

    /// The first one found; Apple's model only when nothing else is there.
    static func first(foundAssistant: String?, hasKey: Bool, apple: AppleModelState) -> SuggestionWriter {
        if foundAssistant != nil { return .assistant }
        if hasKey { return .apiKey }
        return apple.canBeChosen ? .apple : .assistant
    }

    /// "Claude Code found".
    var assistantBadge: String? {
        foundAssistant.map { String(localized: "\($0) found", comment: "kind:badge · an assistant installed on this Mac, “Claude Code found”") }
    }

    /// The chosen provider's key, from an earlier setup.
    var hasSavedKey: Bool { keyAssistant.configuration?.vendor == vendor }

    var canContinue: Bool {
        guard !isChecking else { return false }
        return switch selection {
        case .assistant: true
        case .apiKey: !trimmedKey.isEmpty || hasSavedKey
        case .apple: apple.state.canBeChosen
        }
    }

    /// Keeps the choice; false when the key was refused, with why.
    func finish() async -> Bool {
        guard canContinue else { return false }
        if selection == .apiKey, !trimmedKey.isEmpty {
            isChecking = true
            defer { isChecking = false }
            do {
                try await saveKey()
            } catch {
                guard !Task.isCancelled else { return false }
                errorText = AIProviderError.message(for: error, what: String(localized: "The key wasn’t saved.", comment: "kind:error"))
                return false
            }
        }
        selection.choose(translation: translation, apple: apple)
        return true
    }

    private var trimmedKey: String { key.trimmingCharacters(in: .whitespacesAndNewlines) }

    private func saveKey() async throws {
        let models = try await keyAssistant.check(trimmedKey, vendor: vendor)
        guard let model = models.first else { throw AIProviderError.unreadableResponse(vendor) }
        try keyAssistant.save(
            KeyAssistantConfiguration(vendor: vendor, model: model, keySuffix: "", usesKeyForTranslations: true), key: trimmedKey
        )
        key = ""
    }
}
