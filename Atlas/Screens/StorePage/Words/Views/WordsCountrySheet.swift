//
//  WordsCountrySheet.swift
//  Atlas
//

import SwiftUI

/// "Change Country…": the countries where people see this language's page,
/// by Apple's table. Double-click, or Show Words.
struct WordsCountrySheet: View {
    let countries: WordsCountries
    let onShow: (String) -> Void

    @State private var search = ""
    @State private var selection: String?
    @Environment(\.dismiss) private var dismiss

    init(countries: WordsCountries, country: String, onShow: @escaping (String) -> Void) {
        self.countries = countries
        self.onShow = onShow
        _selection = State(initialValue: country)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.medium) {
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    Text("Change country", comment: "kind:title · Check Words, the sheet")
                        .atlasTextStyle(.title2)
                        .accessibilityAddTraits(.isHeader)
                    Text("The countries where people see your \(countries.locale.name) page.", comment: "kind:description · Check Words, Change Country")
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                TextField(text: $search, prompt: Text("Search", comment: "kind:placeholder · Check Words, Change Country")) {
                    Text("Search countries", comment: "kind:field-label · Check Words, Change Country")
                }
                .labelsHidden()
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("words.country.search")
                list
            }
            .padding(Spacing.xLarge)
            Divider()
            HStack(spacing: Spacing.small) {
                Spacer()
                Button("Cancel", role: .cancel) { dismiss() }
                    .secondaryButton()
                    .keyboardShortcut(.cancelAction)
                    .accessibilityIdentifier("words.country.cancel")
                Button {
                    if let selection { onShow(selection) }
                } label: {
                    Text("Show Words", comment: "kind:button · Check Words, Change Country")
                }
                .primaryButton(isDefault: true)
                .disabled(selection.map { !shown.contains($0) } ?? true)
                .accessibilityIdentifier("words.country.show")
            }
            .buttonBorderShape(.capsule)
            .padding(Spacing.large)
        }
        .frame(width: Metrics.wordCountryWidth)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("words.country")
    }

    private var shown: [String] { countries.matching(search) }

    private var list: some View {
        ScrollViewReader { proxy in
            rows.onAppear { proxy.scrollTo(selection, anchor: .center) }
        }
    }

    private var rows: some View {
        List(selection: $selection) {
            ForEach(shown, id: \.self) { country in
                Text(WordsCountries.name(of: country))
                    .atlasTextStyle(.body)
                    .accessibilityIdentifier("words.country.\(country)")
                    .tag(country)
            }
        }
        .listStyle(.bordered)
        .contextMenu(forSelectionType: String.self) { _ in } primaryAction: { picked in
            if let country = picked.first { onShow(country) }
        }
        .overlay {
            if shown.isEmpty {
                Text("No country with that name sees this page.", comment: "kind:empty-state · Check Words, Change Country")
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .padding(Spacing.large)
            }
        }
        .frame(height: Metrics.wordCountryListHeight)
    }
}
