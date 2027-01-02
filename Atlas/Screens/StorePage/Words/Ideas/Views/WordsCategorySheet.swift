//
//  WordsCategorySheet.swift
//  Atlas
//

import SwiftUI

/// "Change Category…": the categories Apple Ads has a list of searched words
/// for. Double-click, or Show Words.
struct WordsCategorySheet: View {
    let onShow: (AppleAdsGenre) -> Void

    @State private var selection: AppleAdsGenre?
    @Environment(\.dismiss) private var dismiss

    init(genre: AppleAdsGenre?, onShow: @escaping (AppleAdsGenre) -> Void) {
        self.onShow = onShow
        _selection = State(initialValue: genre)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    Text("Change category", comment: "kind:title · Ideas from Apple, the sheet")
                        .atlasTextStyle(.title2)
                        .accessibilityAddTraits(.isHeader)
                    Text("Apple Ads has a list for these categories.", comment: "kind:description · Ideas from Apple, Change Category")
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                list
            }
            .padding(Spacing.xLarge)
            Divider()
            HStack(spacing: Spacing.small) {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .secondaryButton()
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("words.genre.cancel")
                Button {
                    if let selection { onShow(selection) }
                } label: {
                    Text("Show Words", comment: "kind:button · Check Words, Change Country")
                }
                .primaryButton(isDefault: true)
                .disabled(selection == nil)
                .accessibilityIdentifier("words.genre.show")
            }
            .buttonBorderShape(.capsule)
            .padding(Spacing.large)
        }
        .frame(width: Metrics.wordCountryWidth)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("words.genre")
    }

    private var list: some View {
        ScrollViewReader { proxy in
            List(selection: $selection) {
                ForEach(AppleAdsGenre.byName) { genre in
                    Text(genre.name)
                        .atlasTextStyle(.body)
                        .accessibilityIdentifier("words.genre.\(genre.rawValue)")
                        .tag(genre)
                }
            }
            .listStyle(.bordered)
            .contextMenu(forSelectionType: AppleAdsGenre.self) { _ in } primaryAction: { picked in
                if let genre = picked.first { onShow(genre) }
            }
            .frame(height: Metrics.wordCountryListHeight)
            .onAppear { proxy.scrollTo(selection, anchor: .center) }
        }
    }
}
