//
//  MonthlyCountriesSheet.swift
//  Atlas
//

import SwiftUI

/// Choose Countries…: everywhere Apple allows, or a list, with the countries
/// Apple leaves out and why.
struct MonthlyCountriesSheet: View {
    let editor: MonthlyPlanEditor
    let onClose: () -> Void

    @State private var isEverywhere: Bool
    @State private var selection: Set<String>

    init(editor: MonthlyPlanEditor, onClose: @escaping () -> Void) {
        self.editor = editor
        self.onClose = onClose
        _isEverywhere = State(initialValue: editor.isEverywhere)
        _selection = State(initialValue: editor.chosen)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.large) {
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    Text("Where to offer it", comment: "kind:sheet-title")
                        .atlasTextStyle(.title2)
                        .accessibilityAddTraits(.isHeader)
                    Text("Pay monthly, stay 12 months.", comment: "kind:sheet-text")
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                }
                choices
                if !isEverywhere {
                    AppTerritoryChecklist(territories: territories, selection: $selection, listHeight: Metrics.payCountriesListHeight)
                }
                notOffered
            }
            .padding(Spacing.xLarge)
            Divider()
            footer
        }
        .frame(width: Metrics.payCountriesSheetWidth)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("waysToPay.countriesSheet")
    }

    private var allowed: Set<String> { editor.ways.monthlyTerritoryIDs }

    private var territories: [AppTerritory] {
        AppTerritory.sorted(allowed.map { AppTerritory(id: $0) })
    }

    private var choices: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            RadioRow(
                title: String(localized: "Everywhere Apple allows", comment: "kind:option"), detail: WaysToPayText.countries(allowed.count),
                isSelected: isEverywhere
            ) { isEverywhere = true }
                .accessibilityIdentifier("waysToPay.countries.everywhere")
            Divider()
            RadioRow(
                title: String(localized: "Only in some countries", comment: "kind:option"),
                detail: String(localized: "You choose them from the list", comment: "kind:hint"), isSelected: !isEverywhere
            ) { isEverywhere = false }
                .accessibilityIdentifier("waysToPay.countries.some")
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Where to offer it", comment: "kind:sheet-title"))
    }

    /// The countries it's sold in that Apple leaves out: a row each, or one
    /// sentence under the list, which fits the smallest window with it.
    @ViewBuilder
    private var notOffered: some View {
        let left = MonthlyPlanRule.notOffered.filter { editor.ways.prices[$0] != nil }.sorted { $0 > $1 }
        if !left.isEmpty, !isEverywhere {
            Text(
                "Apple doesn’t offer it in \(left.map(WaysToPayText.sentencePlace).formatted(.list(type: .or))). People there pay for the year all at once.",
                comment: "kind:hint · the value reads “the United States or Singapore”"
            )
            .atlasTextStyle(.subheadline)
            .foregroundStyle(Palette.label2)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("waysToPay.countries.notOffered")
        } else if !left.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.small) {
                Text("Not offered by Apple", comment: "kind:section-title")
                    .atlasTextStyle(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.label2)
                ForEach(left, id: \.self) { id in
                    Toggle(isOn: .constant(false)) {
                        VStack(alignment: .leading, spacing: Spacing.tiny) {
                            Text(WaysToPayText.place(id))
                                .atlasTextStyle(.callout)
                                .foregroundStyle(Palette.label)
                            Text("People there pay for the year all at once", comment: "kind:hint")
                                .atlasTextStyle(.subheadline)
                                .foregroundStyle(Palette.label2)
                        }
                    }
                    .toggleStyle(.checkbox)
                    .disabled(true)
                    .padding(.leading, Spacing.small)
                    .accessibilityIdentifier("waysToPay.countries.notOffered.\(id)")
                }
            }
        }
    }

    private var footer: some View {
        HStack(spacing: Spacing.small) {
            if !isEverywhere, selection.isEmpty {
                InlineMessage.error(String(localized: "Choose at least one country.", comment: "kind:error"))
            }
            Spacer(minLength: 0)
            Button(String(localized: "Cancel", comment: "kind:button"), action: onClose)
                .secondaryButton()
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("waysToPay.countries.cancel")
            Button(String(localized: "Done", comment: "kind:button")) {
                editor.choose(selection, isEverywhere: isEverywhere)
                onClose()
            }
            .primaryButton(isDefault: true)
            .disabled(!isEverywhere && selection.isEmpty)
            .accessibilityIdentifier("waysToPay.countries.done")
        }
        .padding(.horizontal, Spacing.xLarge)
        .padding(.vertical, Spacing.medium)
    }
}
