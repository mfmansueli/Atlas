//
//  WriterStepCopy.swift
//  Atlas
//

import Foundation

/// The words of the first run's second step (board 113), with their kinds.
enum WriterStepCopy {
    static let step = String(localized: "Step 2 of 2", comment: "kind:label")
    static let title = String(localized: "Who writes your suggestions?", comment: "kind:title · the first run’s second step")
    static let subtitle = String(localized: "You can change this at any time in Settings.", comment: "kind:description · the first run’s second step")
    /// The board's line, with the one exception: Reply Automatically sends
    /// by itself once the person turns it on.
    static let note = String(
        localized: "You read every suggestion before it goes to Apple. Reply Automatically is off until you turn it on.",
        comment: "kind:description · the first run’s second step, at the bottom"
    )
    static let keyNote = String(
        localized: "The key stays in this Mac’s Keychain.", comment: "kind:description · the first run’s second step with An API key chosen, at the bottom"
    )
    static let limitsTitle = String(localized: "What it doesn’t do", comment: "kind:title · under Apple, on this Mac")
    static var limits: String {
        SuggestionWriter.appleLimits + " " + String(
            localized: "You can add one later.", comment: "kind:description · an assistant or an API key, after what Apple’s model doesn’t do"
        )
    }

    static func keyLabel(_ vendor: AIProviderVendor) -> String {
        String(localized: "\(vendor.title) key", comment: "kind:label · the field for an AI provider’s API key, “Anthropic key”")
    }

    static let otherProvider = String(localized: "or choose another provider", comment: "kind:button · beside “Anthropic key”, opens the list of providers")
}
