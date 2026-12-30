//
//  WordsPage.swift
//  Atlas
//

import SwiftUI

/// Check Words (README-DS §25, §28), opened with Check Words… beside the
/// next version's Keywords: the words as chips, a suggested swap, what
/// Apple's public search shows for each word in one country, and the apps
/// it shows for the chosen one. "‹ Store Page" goes back.
struct WordsPage: View {
    let page: StorePageViewModel
    @State private var viewModel: WordsViewModel
    @Environment(AppleAdsStore.self) private var ads: AppleAdsStore?

    init(page: StorePageViewModel, place: WordsPlace) {
        self.page = page
        _viewModel = State(initialValue: WordsViewModel(page: page, place: place))
    }

    var body: some View {
        VStack(spacing: 0) {
            WordsTopLine(number: page.context?.nextNumber, onBack: page.closeWords)
                .padding(.horizontal, Spacing.xLarge)
                .padding(.vertical, Spacing.small)
            ScrollView {
                VStack(spacing: Metrics.wordCardSpacing) {
                    WordsFieldCard(viewModel: viewModel)
                    suggestion
                    if let pause = viewModel.pause {
                        WordsNote(title: pause.title, text: pause.text)
                            .accessibilityIdentifier("words.pause")
                    }
                    SideColumnLayout(
                        sideWidth: Metrics.wordAppsWidth, minimumMainWidth: Metrics.wordTableMinWidth,
                        spacing: Metrics.wordColumnsSpacing, stackedSpacing: Metrics.wordCardSpacing
                    ) {
                        WordsTableCard(viewModel: viewModel)
                        side
                    }
                }
                // Room for the cards' edge and shadow.
                .padding(.top, Spacing.tiny)
                .padding(.horizontal, Spacing.xLarge)
                .padding(.bottom, Spacing.large)
            }
            .leavesChatRoom()
        }
        .frame(minWidth: LocaleEditorView.minimumWidth, maxHeight: .infinity)
        .onAppear { viewModel.use(ads) }
        .task(id: viewModel.readKey) { await viewModel.readWords() }
        .task(id: viewModel.readKey) { await viewModel.readPopularity() }
        .onChange(of: viewModel.isPending, initial: true) { viewModel.followPush() }
        .onChange(of: viewModel.keywords) { viewModel.followPush() }
        .onChange(of: viewModel.pause?.title) { _, title in
            if let title { AccessibilityNotification.Announcement(title).post() }
        }
        .sheet(item: $viewModel.sheet) { sheet in
            switch sheet {
            case .tryWord: TryWordSheet(viewModel: viewModel)
            case .country: WordsCountrySheet(countries: viewModel.countries, country: viewModel.country, onShow: viewModel.show(country:))
            case .connect:
                if let ads { ConnectAppleAdsSheet(store: ads) }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("words.page")
    }

    @ViewBuilder
    private var suggestion: some View {
        if let suggestion = viewModel.suggestion {
            let swap = viewModel.swap
            FieldSuggestionCard(
                fieldTitle: ListingField.keywords.title,
                suggestion: viewModel.shown(suggestion),
                current: swap?.nowText ?? viewModel.keywords,
                suggested: swap?.suggestedText ?? suggestion.value,
                meta: page.suggestionMeta(suggestion),
                canUseAndEdit: false,
                isRightToLeft: viewModel.locale.isRTL,
                onDismiss: { viewModel.dismiss(suggestion) },
                onUseAndEdit: {},
                onAccept: { viewModel.accept(suggestion) }
            )
        }
    }

    private var side: some View {
        VStack(spacing: Metrics.wordCardSpacing) {
            if let word = viewModel.shownWord {
                WordAppsCard(word: word, reading: viewModel.reading(of: word), onTryAgain: viewModel.tryAgain)
                if viewModel.hasPopularity, viewModel.score(of: word) == .none {
                    WordsNote(
                        title: String(localized: "No popularity score", comment: "kind:title · Check Words, a word without a score"),
                        text: String(
                            localized: "Apple scores only the words people search most. It doesn’t mean nobody searches this one.",
                            comment: "kind:description · Check Words, a word without a score"
                        )
                    )
                    .accessibilityIdentifier("words.noScore")
                }
            }
            if ads != nil { WordsAdsNote(viewModel: viewModel) }
        }
    }
}
