//
//  MCPSuggestionSession+Text.swift
//  Atlas
//

import Foundation

/// What the session says about an item: the note beside an applied value,
/// why one can't be taken, its name in the activity log; and App Privacy's
/// texts, checked.
extension MCPSuggestionSession {
    static func waitsNote(_ version: QueuedAppVersion) -> String {
        String(localized: """
        Version \(version.versionString) is queued in Review & Push, so this waits there with it, as the assistant’s: when the person pushes, Atlas creates the version, then writes this into it. Discarding the version discards it.
        """)
    }

    /// An applied Yes to third-party content: only the person can say they
    /// have the rights.
    static var rightsNote: String {
        String(localized: "It waits in Review & Push until the person confirms in Atlas that they have the rights to the third-party content.")
    }

    /// An applied Sign-in required: the password is the person's to type.
    static var passwordNote: String {
        String(localized: "The person types the demo account’s password in Atlas: it’s never read or sent over MCP.")
    }

    // MARK: - App Privacy

    /// App Privacy's value for one language: its User Privacy Choices URL,
    /// which "" clears, or the policy's text for Apple TV, which Apple
    /// requires.
    func privacyValue(_ value: String, for slot: AppInformationSuggestionSlot) throws(MCPSuggestionRefusal) -> String {
        let value = slot.normalized(value) ?? ""
        if case .appleTVPolicy = slot {
            guard !value.isEmpty else { throw .invalidValue(String(localized: "The value is empty.")) }
        } else {
            guard value.isEmpty || ListingFieldValidator.isValidURL(value) else {
                throw .invalidValue(String(localized: "Not a full web address, like https://example.com.", comment: "kind:error"))
            }
        }
        return value
    }

    // MARK: - Names

    /// Why Games subcategories can't be suggested: the primary (or, for
    /// the secondary pair, the secondary) category isn't Games.
    func notAGame(secondary: Bool, in draft: MCPAppInformationDraft) -> String {
        guard secondary else {
            let category = AppCategory.name(for: draft.general.primaryCategory)
            return String(localized: "Games subcategories need Games as the primary category, and \(app.name)’s is \(category).")
        }
        let category = draft.general.secondaryCategory.map { AppCategory.name(for: $0) } ?? String(localized: "none")
        return String(localized: "Secondary Games subcategories need Games as the secondary category, and \(app.name)’s is \(category).")
    }

    /// "Lumen Journal · de-DE · Subtitle", "Lumen Journal · App Review ·
    /// Notes", "Lumen Journal · Accessibility · Apple Watch · VoiceOver".
    func target(of item: MCPSuggestionItem) -> String {
        switch item.area {
        case .storePage:
            return [app.name, item.locale, ListingField.matching(item.field)?.title ?? item.field].compactMap(\.self).joined(separator: " · ")
        case .appInformation:
            guard let slot = information.flatMap({ try? Self.slot(of: item, in: $0) }) else { return [app.name, item.field].joined(separator: " · ") }
            return [app.name, slot.scope.title, slot.title].joined(separator: " · ")
        }
    }
}
