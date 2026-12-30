//
//  ScreenshotsLanguageStrip.swift
//  Atlas
//

import SwiftUI

/// The language strip that scrolls sideways (board 93A), App Information's
/// `PageCardStrip`: All Languages first with the total suggested, then each
/// language with its flag and state ("2 suggested" purple, "3 not pushed"
/// accent, "On the App Store", "Uses English (U.S.)"). Opening one scrolls the strip to
/// it. Cards are `screenshots.strip.all` and `screenshots.strip.<code>`;
/// ⌘[ and ⌘] open the previous or next language with suggestions, as the
/// language bar's arrows did.
struct ScreenshotsLanguageStrip: View {
    @Bindable var viewModel: ScreenshotsViewModel

    @Environment(AppPreferences.self) private var preferences

    var body: some View {
        PageCardStrip(
            items: viewModel.stripItems,
            selection: $viewModel.stripSelection,
            label: String(localized: "Languages", comment: "kind:label · VoiceOver name of Screenshots' language strip"),
            identifier: "screenshots.strip",
            moreTitle: String(localized: "Show More Languages", comment: "kind:button · scrolls Screenshots' language strip")
        )
        .background {
            ScreenshotsLanguageShortcuts(model: viewModel.languageBarModel(acceptsRightAway: preferences.acceptsAllWithoutAsking)) { locale in
                viewModel.stripSelection = .language(locale)
            }
        }
    }
}
