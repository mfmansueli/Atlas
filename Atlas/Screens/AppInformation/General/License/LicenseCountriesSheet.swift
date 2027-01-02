//
//  LicenseCountriesSheet.swift
//  Atlas
//

import SwiftUI

/// Choose…: every country, or the ones your own license agreement is for.
struct LicenseCountriesSheet: View {
    let territories: [AppTerritory]
    let onDone: (Set<String>) -> Void

    @State private var isEverywhere: Bool
    @State private var selection: Set<String>

    @Environment(\.dismiss) private var dismiss

    private static let identifier = "appInformation.general.license.countriesSheet"

    init(territories: [AppTerritory], selection: Set<String>, onDone: @escaping (Set<String>) -> Void) {
        self.territories = territories
        self.onDone = onDone
        _isEverywhere = State(initialValue: territories.allSatisfy { selection.contains($0.id) })
        _selection = State(initialValue: selection)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: Spacing.large) {
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    Text("Where your agreement applies", comment: "kind:sheet-title")
                        .atlasTextStyle(.title2)
                        .accessibilityAddTraits(.isHeader)
                    Text("Elsewhere, people agree to Apple’s standard one.", comment: "kind:sheet-text")
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                }
                choices
                if !isEverywhere {
                    AppTerritoryChecklist(territories: territories, selection: $selection, listHeight: Metrics.payCountriesListHeight)
                }
            }
            .padding(Spacing.xLarge)
            Divider()
            footer
        }
        .frame(width: Metrics.payCountriesSheetWidth)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(Self.identifier)
    }

    private var choices: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            RadioRow(
                title: String(localized: "Every country", comment: "kind:value · where the license agreement applies"),
                detail: WaysToPayText.countries(territories.count), isSelected: isEverywhere
            ) { isEverywhere = true }
                .accessibilityIdentifier("\(Self.identifier).everywhere")
            Divider()
            RadioRow(
                title: String(localized: "Only in some countries", comment: "kind:option"),
                detail: String(localized: "You choose them from the list", comment: "kind:hint"), isSelected: !isEverywhere
            ) { isEverywhere = false }
                .accessibilityIdentifier("\(Self.identifier).some")
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Where your agreement applies", comment: "kind:sheet-title"))
    }

    private var footer: some View {
        HStack(spacing: Spacing.small) {
            if !isEverywhere, selection.isEmpty {
                InlineMessage.error(String(localized: "Choose at least one country.", comment: "kind:error"))
            }
            Spacer(minLength: 0)
            Button(String(localized: "Cancel", comment: "kind:button")) { dismiss() }
                .secondaryButton()
                .keyboardShortcut(.cancelAction)
                .accessibilityIdentifier("\(Self.identifier).cancel")
            Button(String(localized: "Done", comment: "kind:button")) {
                onDone(isEverywhere ? Set(territories.map(\.id)) : selection)
                dismiss()
            }
            .primaryButton(isDefault: true)
            .disabled(!isEverywhere && selection.isEmpty)
            .accessibilityIdentifier("\(Self.identifier).done")
        }
        .padding(.horizontal, Spacing.xLarge)
        .padding(.vertical, Spacing.medium)
    }
}

#Preview {
    LicenseCountriesSheet(territories: ["BRA", "FRA", "USA"].map { AppTerritory(id: $0) }, selection: ["BRA"]) { _ in }
}
