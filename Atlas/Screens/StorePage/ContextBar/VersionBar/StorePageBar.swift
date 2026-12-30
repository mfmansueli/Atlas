//
//  StorePageBar.swift
//  Atlas
//

import SwiftUI

/// The Store Page's version bar (README-DS §20): the language picker, one
/// sentence about the version in view, and the buttons for it. The picker
/// keeps its place when the tab changes; Coverage, which shows every
/// language, has none. The ⋯ menu ends it.
struct StorePageBar: View {
    @Bindable var viewModel: StorePageViewModel
    let context: StoreVersionContext

    @Environment(AppPreferences.self) private var preferences
    /// Nil in previews and scenes without the app's gate.
    @Environment(ProGate.self) private var pro: ProGate?
    /// The window's kept models: the version's release is one of them.
    @Environment(WorkspaceSectionModels.self) private var sectionModels: WorkspaceSectionModels?

    var body: some View {
        let languages = viewModel.mode == .editor ? viewModel.languageBarModel(acceptsRightAway: preferences.acceptsAllWithoutAsking) : nil
        let content = viewModel.barContent(context, languages: languages)
        if let languages {
            bar(content, languages: languages) {
                LanguagePickerButton(
                    model: languages, style: .full, onSelect: select, onAcceptAll: content.takesSuggestions ? { acceptAll(languages) } : nil
                )
            }
        } else {
            bar(content, languages: nil) { EmptyView() }
        }
    }

    private func bar(_ content: StorePageBarContent, languages: LanguageBarModel?, @ViewBuilder leading: @escaping () -> some View) -> some View {
        VersionBar(
            tone: content.tone, title: content.title, text: content.text, error: release?.actionError,
            identifier: "storePage.versionStrip", textIdentifier: "storePage.versionStatus", errorIdentifier: "storePage.versionError",
            leading: leading
        ) {
            // The ⋯ menu stays with the last button when the row wraps.
            if content.takesSuggestions, let languages, languages.totalCount > 0 {
                button(for: content.action)
                acceptButtons(languages, showsHere: content.action == .none)
                HStack(spacing: Spacing.small) {
                    LanguageBarArrows(model: languages, onSelect: select)
                    StorePageMoreMenu(viewModel: viewModel)
                }
            } else {
                HStack(spacing: Spacing.small) {
                    button(for: content.action)
                    StorePageMoreMenu(viewModel: viewModel)
                }
            }
        } footer: {
            if content.takesSuggestions, let languages, languages.showsAcceptsRightAway {
                LanguageBarAcceptsRightAwayLine {
                    preferences.acceptsAllWithoutAsking = false
                    viewModel.toast = ToastMessage(text: String(localized: "Accept All Languages shows the suggestions first again."))
                }
            }
        }
    }

    /// The release model, while it's about this version.
    private var release: ReleaseViewModel? { sectionModels?.release(of: context) }

    // MARK: - Buttons

    @ViewBuilder
    private func button(for action: StorePageBarContent.Action) -> some View {
        switch action {
        case .edit:
            Button {
                viewModel.startNextVersion()
            } label: {
                Text("Edit for \(context.nextNumber)", comment: "kind:button · Store Page, starts the next version")
            }
            .primaryButton()
            .accessibilityIdentifier("storePage.editForNext")
        case .writeLanguage:
            Button {
                viewModel.startNextVersion()
            } label: {
                Text("Write It for \(context.nextNumber)", comment: "kind:button · Store Page, a language that isn’t on the App Store")
            }
            .primaryButton()
            .accessibilityIdentifier("storePage.writeLanguage")
        case .release:
            if let release { VersionReleaseButton(context: context, release: release, identifier: "storePage") }
        case .seeWhy:
            VersionSeeWhyButton(identifier: "storePage")
        case .none:
            EmptyView()
        }
    }

    /// `showsHere` is off after a rejection: See Why comes first there, and
    /// each text still has its own Accept.
    @ViewBuilder
    private func acceptButtons(_ languages: LanguageBarModel, showsHere: Bool) -> some View {
        if showsHere, languages.hereCount > 0 {
            Button(languages.acceptHereTitle) {
                viewModel.acceptAllSuggestions(in: languages.current)
            }
            .secondaryButton()
            .accessibilityIdentifier("languageBar.acceptHere")
        }
        LanguageBarAcceptAllButton(model: languages, showsProChip: pro.showsMarks && languages.withSuggestions.count > 1) {
            acceptAll(languages)
        }
        .primaryButton()
    }

    private func select(_ locale: StoreLocale) {
        viewModel.editorLocale = locale
        viewModel.editorFocus = nil
    }

    private func acceptAll(_ languages: LanguageBarModel) {
        // One language's suggestions are free with Accept Here too.
        let count = languages.withSuggestions.count
        let accept = { viewModel.acceptAllLanguages(withoutAsking: preferences.acceptsAllWithoutAsking) }
        if count > 1 {
            pro.require(.acceptAllLanguages(suggestions: languages.totalCount, languages: count), then: accept)
        } else {
            accept()
        }
    }
}
