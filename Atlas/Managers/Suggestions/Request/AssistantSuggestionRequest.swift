//
//  AssistantSuggestionRequest.swift
//  Atlas
//

import Foundation

/// "Ask Claude Code…": the prompt was copied and Atlas waits for the
/// assistant's suggestions. MCP is driven by the client, so the app can't
/// start it; it can only count what arrives. Over once the assistant goes
/// quiet after sending something, or reaches the total it announced.
struct AssistantSuggestionRequest: Hashable, Sendable {
    var appID: StoreApp.ID
    var area: SuggestionArea
    /// The assistant asked, e.g. "Claude Code".
    var client: String
    /// What was copied, e.g. "Suggest Store Page text for Lumen 1.4…".
    var prompt: String
    var startedAt: Date
    /// Suggestions from `client` for this app since the request began.
    var received = 0
    /// How many the assistant said it would send in all (`suggest_fields`'
    /// `total`), when it said.
    var total: Int?

    /// The fields its prompt asks for, which Suggest Everything leaves to
    /// it while it goes on: the Store Page's subtitle, promotional text and
    /// What’s New in every language, or App Information's General and App
    /// Review fields.
    func covers(_ target: SuggestionTarget) -> Bool {
        switch area {
        case .storePage:
            guard case .storePage = target.scope, let field = ListingField(rawValue: target.field) else { return false }
            return [.subtitle, .promotionalText, .whatsNew].contains(field)
        case .appInformation:
            guard case .field = AppInformationSuggestionSlot(target: target) else { return false }
            return true
        }
    }

    /// Something arrived: the popover closes and the banner takes over.
    var isReceiving: Bool { received > 0 }

    var isComplete: Bool {
        guard let total else { return false }
        return received >= total
    }

    /// "Sending suggestions · 2 of 4" (above 20, "· 38% · 97 of 255", as
    /// `AIProgress` counts), or "· 2 so far" without a total.
    var progressText: String {
        guard let total else { return String(localized: "Sending suggestions · \(received) so far") }
        let progress = AIProgress(done: received, total: max(total, received))
        guard progress.total > AIProgress.countLimit else {
            return String(localized: "Sending suggestions · \(received) of \(max(total, received))")
        }
        return String(localized: "Sending suggestions · \(progress.label)", comment: "kind:progress-step")
    }

    /// For the banner's bar; nil without a total.
    var fraction: Double? {
        guard let total, total > 0 else { return nil }
        return min(1, Double(received) / Double(total))
    }

    /// The toast once it's over: "Claude Code sent 4 suggestions. Nothing
    /// changes until you accept them."
    var finishedText: String {
        if AppleModelSource.isSource(client) { return appleFinishedText }
        return received == 1
            ? String(localized: "\(client) sent 1 suggestion. Nothing changes until you accept it.")
            : String(localized: "\(client) sent \(received) suggestions. Nothing changes until you accept them.")
    }

    /// "Apple’s model wrote 4 suggestions…": it runs here, it sends nothing.
    private var appleFinishedText: String {
        received == 1
            ? String(
                localized: "Apple’s model wrote 1 suggestion. Nothing changes until you accept it.",
                comment: "kind:toast · Store Page, after Write with Apple’s model"
            )
            : String(
                localized: "Apple’s model wrote \(received) suggestions. Nothing changes until you accept them.",
                comment: "kind:toast · Store Page, after Write with Apple’s model"
            )
    }

    /// The window's toast after an ask from the toolbar's flight: where
    /// the suggestions are.
    var askFinishedText: String {
        received == 1
            ? String(localized: "\(client) finished \(area.title): 1 suggestion, in purple. Nothing changes until you accept it.")
            : String(localized: "\(client) finished \(area.title): \(received) suggestions, in purple. Nothing changes until you accept them.")
    }
}
