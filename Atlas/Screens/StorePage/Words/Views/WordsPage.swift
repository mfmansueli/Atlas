//
//  WordsPage.swift
//  Atlas
//

import SwiftUI

/// Check Words (README-DS §25, §28, §36), opened with Check Words… beside the
/// next version's Keywords: the words as chips over two tabs. Your Words has
/// a suggested swap, what Apple's public search shows for each word in one
/// country, and the apps it shows for the chosen one; Ideas from Apple, what
/// Apple Ads suggests. "‹ Store Page" goes back.
struct WordsPage: View {
    let page: StorePageViewModel
    @State private var viewModel: WordsViewModel
    @State private var ideas: IdeasViewModel
    @Environment(AppleAdsStore.self) private var ads: AppleAdsStore?

    init(page: StorePageViewModel, place: WordsPlace) {
        self.page = page
        let viewModel = WordsViewModel(page: page, place: place)
        _viewModel = State(initialValue: viewModel)
        _ideas = State(initialValue: IdeasViewModel(words: viewModel))
    }

    var body: some View {
        VStack(spacing: 0) {
            WordsTopLine(number: page.context?.nextNumber, onBack: page.closeWords)
                .padding(.horizontal, Spacing.xLarge)
                .padding(.vertical, Spacing.small)
            ScrollView {
                VStack(spacing: Metrics.wordCardSpacing) {
                    WordsFieldCard(viewModel: viewModel)
                    tabs
                    switch viewModel.tab {
                    case .yours: yourWords
                    case .ideas: IdeasTab(viewModel: ideas)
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
        .task(id: ideas.readKey) { await ideas.read() }
        .onChange(of: viewModel.isPending, initial: true) { viewModel.followPush() }
        .onChange(of: viewModel.keywords) { viewModel.followPush() }
        .onChange(of: viewModel.pause?.title) { _, title in
            if let title { AccessibilityNotification.Announcement(title).post() }
        }
        .onChange(of: ideas.pause) { _, pause in
            if let pause { AccessibilityNotification.Announcement("\(pause.title). \(pause.text)").post() }
        }
        .sheet(item: $viewModel.sheet) { sheet in
            switch sheet {
            case .tryWord: TryWordSheet(viewModel: viewModel)
            case .country: WordsCountrySheet(countries: viewModel.countries, country: viewModel.country, onShow: viewModel.show(country:))
            case .connect:
                if let ads { ConnectAppleAdsSheet(store: ads) }
            case let .makeRoom(words): MakeRoomSheet(viewModel: ideas, words: words)
            case .category: WordsCategorySheet(genre: ideas.genre, onShow: ideas.show)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("words.page")
    }

    private var tabs: some View {
        HStack {
            FittingSegmentedPicker(
                label: String(localized: "Check Words views", comment: "kind:accessibility-label · the two tabs"),
                options: WordsTab.allCases.map { ($0, $0.title) },
                selection: $viewModel.tab
            )
            .fixedSize()
            .accessibilityIdentifier("words.tabs")
            Spacer(minLength: 0)
        }
    }

    @ViewBuilder
    private var yourWords: some View {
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
