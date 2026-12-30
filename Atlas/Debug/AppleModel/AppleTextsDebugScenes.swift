//
//  AppleTextsDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Store Page with only Apple's model chosen (README-DS §27.1):
/// - `sp-apple`: "Write with Apple’s model" open, before it writes.
/// - `sp-apple-wait`: macOS is still preparing the model.
/// - `sp-apple-lang`: Japanese and German are left out, and said so.
/// - `sp-apple-done`: the texts it wrote, as suggestions.
enum AppleTextsDebugScenes {
    static let ids = ["sp-apple", "sp-apple-wait", "sp-apple-lang", "sp-apple-done"]

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        let store = SuggestionsSampleData.store(includesAssistant: false)
        return SuggestionsDebugScenes.storePage(.off, store: store) { model in
            model.openEditor(.englishUS)
            guard id == "sp-apple-done" else {
                model.requestsAsk = true
                return
            }
            let texts = AppleShortTextsModel(center: .shared, page: model, suggestions: store, appID: model.app.id, area: .storePage)
            _ = await texts.write()
        }
    }
}
#endif
