//
//  AppleTextModel.swift
//  Atlas
//

import Foundation

/// What Atlas asks of Apple's on-device model: replies to reviews, what
/// people write about, and a promotional text. The live one
/// (`LiveAppleTextModel`) runs on this Mac only; tests and DEBUG scenes
/// answer from canned lines.
@MainActor
protocol AppleTextModel: AnyObject {
    var state: AppleModelState { get }

    /// Whether it writes in the language of `code` ("de", "pt-BR").
    func writes(in code: String) -> Bool

    /// A reply in the review's language, and what it means in the app's.
    func reply(to review: AppReview, app: String, rule: AutoReplyRule) async throws -> AppleReplyDraft

    /// What the reviews are about, by their place in `reviews`.
    func themes(in reviews: [AppReview], app: String) async throws -> [AppleThemeDraft]

    /// A promotional text for the app, in one language, from its own
    /// description.
    func promotionalText(from source: AppleShortTextRequest) async throws -> String
}
