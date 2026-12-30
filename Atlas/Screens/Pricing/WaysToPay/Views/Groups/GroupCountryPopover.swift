//
//  GroupCountryPopover.swift
//  Atlas
//

import SwiftUI

/// Change Country…: the country the steps are set in. The steps go along, as
/// they'd be there.
struct GroupCountryPopover: View {
    let editor: GroupPricesEditor
    @Binding var isPresented: Bool

    @State private var search = ""

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            TextField(String(localized: "Find a country", comment: "kind:placeholder"), text: $search)
                .textFieldStyle(.roundedBorder)
                .accessibilityIdentifier("waysToPay.groups.country.search")
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(shown, id: \.self) { id in
                        RadioRow(title: WaysToPayText.place(id), isSelected: id == editor.territoryID) { choose(id) }
                            .accessibilityIdentifier("waysToPay.groups.country.\(id)")
                    }
                }
            }
            .frame(height: Metrics.payCountryListHeight)
        }
        .padding(Spacing.medium)
        .frame(width: Metrics.payStartsPopoverWidth)
    }

    private var shown: [String] {
        let query = search.trimmingCharacters(in: .whitespaces)
        return editor.ways.prices.keys
            .filter { query.isEmpty || WaysToPayText.place($0).localizedStandardContains(query) || $0.localizedStandardContains(query) }
            .sorted { WaysToPayText.place($0) < WaysToPayText.place($1) }
    }

    private func choose(_ id: String) {
        isPresented = false
        Task { await editor.changeTerritory(id) }
    }
}
