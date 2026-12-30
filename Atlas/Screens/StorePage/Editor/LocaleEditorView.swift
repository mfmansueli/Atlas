//
//  LocaleEditorView.swift
//  Atlas
//

import SwiftUI

/// One language of the version in view: its texts and, when there's room,
/// its App Store page beside them. A version to read (the one on the App
/// Store, or the next while Apple has it) is one card of texts; the one
/// being written has a card per field with its suggestion inside. Languages
/// the app supports and the App Store doesn't have show as a banner on the
/// App Store's languages, a card on their own tab until added, and a note
/// once added.
struct LocaleEditorView: View {
    @Bindable var viewModel: StorePageViewModel

    /// The banners above the fields wrap their text (`fixedSize` vertically)
    /// outside the scroll view, so the window's minimum height is measured
    /// with them. Without a minimum width they're measured nearly 0 wide,
    /// one word a line, and the page grows past the window. The widest
    /// sidebar (360) and this fit the smallest window (860).
    static let minimumWidth: CGFloat = 500

    @Environment(\.undoManager) private var undoManager
    @State private var width: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.storePageBlockSpacing) {
            if let locale = viewModel.editorLocale {
                if !viewModel.isReading { panel(in: locale) }
                if !viewModel.isReading, viewModel.showsEmptyLocale(locale) {
                    EmptyLocaleView(viewModel: viewModel, locale: locale)
                } else {
                    HStack(alignment: .top, spacing: Spacing.large) {
                        if viewModel.isReading {
                            StorePageReadCard(viewModel: viewModel, locale: locale)
                        } else {
                            fields(in: locale)
                        }
                        if width >= Metrics.storePreviewMinPageWidth {
                            StorePagePreviewPane(viewModel: viewModel, locale: locale)
                        }
                    }
                }
            } else {
                Spacer()
            }
        }
        .padding(.horizontal, 20)
        .frame(minWidth: Self.minimumWidth, maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }
        .onAppear { viewModel.undoManager = undoManager }
        .onChange(of: undoManager) { viewModel.undoManager = undoManager }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("storePage.editor")
    }

    /// No stack of its own: with nothing to say it takes no space, and the
    /// texts start where they do on the other tab.
    @ViewBuilder
    private func panel(in locale: StoreLocale) -> some View {
        if viewModel.tracksSuggestions {
            SuggestionsPanel(
                appID: viewModel.app.id,
                area: .storePage,
                scopes: [.storePage(locale)],
                hidesCTA: $viewModel.hidesAssistantCTA,
                appName: viewModel.app.name
            )
        }
        newLanguages(in: locale)
    }

    /// The project's languages: on an App Store language, the ones to add;
    /// on a suggested one, why and Create Page; on an added one, that its
    /// page comes with the push.
    @ViewBuilder
    private func newLanguages(in locale: StoreLocale) -> some View {
        if viewModel.isPendingLanguage(locale) {
            NewLanguageCard(
                title: viewModel.newLanguageTitle(locale),
                text: viewModel.newLanguageText(locale),
                onNotNow: { viewModel.declineLanguage(locale) },
                onCreate: { viewModel.createPage(locale) }
            )
        } else if viewModel.isAddedLanguage(locale) {
            NewLanguageAddedBanner { viewModel.removeLanguage(locale) }
        } else if !viewModel.isNewLanguage(locale), let text = viewModel.newLanguagesBannerText {
            NewLanguagesBanner(
                text: text,
                addTitle: viewModel.addAllLanguagesTitle,
                onReview: { viewModel.presentNewLanguages() },
                onAddAll: { viewModel.addAllPendingLanguages() }
            )
        }
    }

    private func fields(in locale: StoreLocale) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 10) {
                    ForEach(viewModel.editorFields(in: locale)) { field in
                        EditorFieldRow(viewModel: viewModel, field: field, locale: locale)
                            .id(field)
                    }
                }
                .padding(2)
                .padding(.bottom, 18)
            }
            .leavesChatRoom()
            .frame(maxWidth: .infinity)
            .task(id: ListingFieldKey(locale, viewModel.editorFocus ?? .name)) {
                guard let field = viewModel.editorFocus else { return }
                await Task.yield()
                proxy.scrollTo(field, anchor: .top)
            }
        }
    }
}
