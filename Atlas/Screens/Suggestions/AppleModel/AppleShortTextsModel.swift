//
//  AppleShortTextsModel.swift
//  Atlas
//

import Foundation
import Observation

/// "Write with Apple's model" (README-DS §27.1): a promotional text for
/// each language Apple's model writes, one after another on this Mac. They
/// arrive as suggestions, to read and accept like any other; the languages
/// it doesn't write are named before it starts.
@MainActor
@Observable
final class AppleShortTextsModel {
    enum Phase: Hashable {
        case ready
        case writing(done: Int)
        case failed(String)
    }

    enum Outcome: Hashable {
        /// They're in the store; the request's toast follows.
        case written
        /// It wrote none that could be suggested, with what to say.
        case nothing(String)
        case cancelled
    }

    let center: AppleModelCenter
    let page: any AppleShortTextsWriting
    let suggestions: FieldSuggestionStore
    let appID: StoreApp.ID
    let area: SuggestionArea
    private(set) var phase: Phase = .ready
    /// The languages it will write, and the ones it leaves out.
    let requests: [AppleShortTextRequest]
    let leftOut: [AppleShortTextRequest]

    init(
        center: AppleModelCenter, page: any AppleShortTextsWriting, suggestions: FieldSuggestionStore, appID: StoreApp.ID, area: SuggestionArea
    ) {
        self.center = center
        self.page = page
        self.suggestions = suggestions
        self.appID = appID
        self.area = area
        let texts = page.appleShortTexts()
        requests = texts.filter { center.writes(in: $0.localeCode) }
        leftOut = texts.filter { !center.writes(in: $0.localeCode) }
    }

    // MARK: - Reading

    var isWriting: Bool {
        if case .writing = phase { return true }
        return false
    }

    var canWrite: Bool { center.state == .ready && !requests.isEmpty && !isWriting }

    var title: String {
        String(localized: "Write with Apple’s model", comment: "kind:title · Store Page, short texts by Apple’s on-device model")
    }

    var intro: String {
        requests.isEmpty
            ? String(
                localized: "Apple’s model writes from your description. None of these languages has one it can read.",
                comment: "kind:description · Store Page, no language for Apple’s model to write"
            )
            : String(
                localized: "The promotional text in \(requests.count) languages, from your description. You read each one before it’s used.",
                comment: "kind:description · Store Page, what Apple’s model will write"
            )
    }

    /// "Left out: Thai and Hebrew. Apple’s model doesn’t write them."
    var leftOutText: String? {
        guard !leftOut.isEmpty else { return nil }
        let shown = leftOut.prefix(3).map(\.languageName)
        let names = leftOut.count > shown.count
            ? (shown + [String(localized: "\(leftOut.count - shown.count) more", comment: "kind:other · the last of a list of languages")])
            : Array(shown)
        return String(
            localized: "Left out: \(names.formatted(.list(type: .and))). Apple’s model doesn’t write in these languages.",
            comment: "kind:description · languages Apple’s model leaves out"
        )
    }

    /// What it waits for instead of writing; nil when it can start.
    var waitingText: String? {
        switch center.state {
        case .ready: nil
        case .gettingReady:
            String(localized: "Waiting for Apple’s model", comment: "kind:loading · a review whose reply Apple’s model will write")
        case .off, .unsupported, .unavailable: center.state.line
        }
    }

    /// "Writing · 2 of 5 languages".
    var progressText: String? {
        guard case let .writing(done) = phase else { return nil }
        return String(
            localized: "Writing · \(done) of \(requests.count) languages", comment: "kind:progress-step · Apple’s model writes one language after another"
        )
    }

    // MARK: - Writing

    func write() async -> Outcome {
        guard canWrite else { return .cancelled }
        var items: [KeyAssistantSuggestionItem] = []
        phase = .writing(done: 0)
        for (index, request) in requests.enumerated() {
            if let item = await text(for: request) { items.append(item) }
            // What was written before Cancel isn't kept: nothing half done.
            guard !Task.isCancelled else {
                phase = .ready
                return .cancelled
            }
            phase = .writing(done: index + 1)
        }
        phase = .ready
        let client = AppleModelSource.client
        suggestions.beginRequest(appID: appID, area: area, client: client, prompt: title)
        let count = page.addGeneratedSuggestions(items, client: client)
        guard count > 0 else {
            suggestions.cancelRequest()
            return .nothing(String(
                localized: "Apple’s model wrote nothing new to suggest.", comment: "kind:toast · Store Page, after Write with Apple’s model"
            ))
        }
        suggestions.noteExpectedTotal(count, client: client, appID: appID)
        return .written
    }

    /// One language, asked twice at most: the first answer may be too long
    /// or break a rule for store texts.
    private func text(for request: AppleShortTextRequest) async -> KeyAssistantSuggestionItem? {
        for _ in 0..<2 {
            guard !Task.isCancelled, let answer = try? await center.model.promotionalText(from: request) else { return nil }
            let text = answer.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines.union(CharacterSet(charactersIn: "\"“”")))
            guard Self.isUsable(text, for: request) else { continue }
            return KeyAssistantSuggestionItem(
                locale: request.localeCode, field: ListingField.promotionalText.rawValue, value: text,
                reason: String(
                    localized: "Written on this Mac from your description in \(request.languageName).", comment: "kind:why · a text Apple’s model wrote"
                )
            )
        }
        return nil
    }

    static func isUsable(_ text: String, for request: AppleShortTextRequest) -> Bool {
        !text.isEmpty && text.count <= request.limit && text != request.current
            && StoreTextGuidelineCheck.issues(in: text, for: ListingField.promotionalText).isEmpty
    }
}
