//
//  ScreenshotsLanguageStrip.swift
//  Atlas
//

import SwiftUI

/// The language strip that scrolls sideways (board 93A), App Information's
/// `PageCardStrip`: All Languages first with the total suggested, then each
/// language with its state ("2 suggested" purple, "3 not pushed" accent,
/// "Live", "Uses English (U.S.)"). Opening one scrolls the strip to it.
///
/// Agent 1 owns this file. Phase 0 stub: the old language bar.
struct ScreenshotsLanguageStrip: View {
    @Bindable var viewModel: ScreenshotsViewModel

    @Environment(AppPreferences.self) private var preferences
    /// Nil in previews and scenes without the app's gate.
    @Environment(ProGate.self) private var pro: ProGate?

    var body: some View {
        let model = viewModel.languageBarModel(acceptsRightAway: preferences.acceptsAllWithoutAsking)
        LanguageBar(model: model, showsProChip: pro.isFree && model.withSuggestions.count > 1) { locale in
            viewModel.pageLocale = locale
            viewModel.pageShowsAll = false
        } onAcceptAll: {
            let languages = model.withSuggestions.count
            let accept = {
                _ = Task { await viewModel.acceptAllCaptions(withoutAsking: preferences.acceptsAllWithoutAsking) }
            }
            if languages > 1 {
                pro.require(.acceptAllLanguages(suggestions: model.totalCount, languages: languages), then: accept)
            } else {
                accept()
            }
        } onAcceptHere: {
            Task { await viewModel.acceptCaptionsHere() }
        } onAskFirst: {
            preferences.acceptsAllWithoutAsking = false
            viewModel.captionToast = ToastMessage(text: String(localized: "Accept All Languages shows the suggestions first again."))
        } trailing: {
            EmptyView()
        }
    }
}
