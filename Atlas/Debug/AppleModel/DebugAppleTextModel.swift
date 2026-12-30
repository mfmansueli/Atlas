//
//  DebugAppleTextModel.swift
//  Atlas
//

#if DEBUG
import Foundation

/// Apple's model for DEBUG scenes and tests: any state, canned answers,
/// never the real one. It writes in every language but `leavesOut`.
@MainActor
final class DebugAppleTextModel: AppleTextModel {
    var state: AppleModelState
    var leavesOut: Set<String>
    var error: AppleModelError?
    /// Answers for reviews without a canned one.
    var fallback = "Thank you for writing. We’re looking into it."
    var themes: [AppleThemeDraft] = []
    /// The reviews it was asked about, in order.
    private(set) var asked: [AppReview.ID] = []

    init(state: AppleModelState, leavesOut: Set<String> = [], error: AppleModelError? = nil) {
        self.state = state
        self.leavesOut = leavesOut
        self.error = error
    }

    func writes(in code: String) -> Bool {
        let language = Locale.Language(identifier: code).languageCode?.identifier ?? code
        return !leavesOut.contains(language)
    }

    func reply(to review: AppReview, app _: String, rule _: AutoReplyRule) async throws -> AppleReplyDraft {
        asked.append(review.id)
        if let error { throw error }
        guard let canned = SampleReviewsData.suggestions[review.id] else { return AppleReplyDraft(text: fallback) }
        return AppleReplyDraft(text: canned.text, meaning: canned.meaning)
    }

    func themes(in _: [AppReview], app _: String) async throws -> [AppleThemeDraft] {
        if let error { throw error }
        return themes
    }

    func promotionalText(from source: AppleShortTextRequest) async throws -> String {
        if let error { throw error }
        return switch Locale.Language(identifier: source.localeCode).languageCode?.identifier {
        case "de": "Schreib jeden Abend drei Zeilen und sieh, wie dein Monat wirklich war."
        case "fr": "Écrivez trois lignes chaque soir et voyez à quoi ressemblait votre mois."
        case "ja": "毎晩3行書くだけ。1か月がどんな日々だったか、ひと目でわかります。"
        case "es": "Escribe tres líneas cada noche y descubre cómo fue tu mes."
        case "it": "Scrivi tre righe ogni sera e scopri com’è andato il tuo mese."
        case "pt": "Escreva três linhas toda noite e veja como foi o seu mês."
        default: "Write three lines every evening and see what your month was really like."
        }
    }
}
#endif
