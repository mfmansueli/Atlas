//
//  IdeaTableHeader.swift
//  Atlas
//

import SwiftUI

/// The columns' names over Apple's words or phrases. What can be done needs
/// none.
struct IdeaTableHeader: View {
    let name: String

    var body: some View {
        WordColumnsLayout(hasPopularity: true) {
            Text(name)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("Popularity", comment: "kind:column · Check Words, Apple's popularity score")
                .padding(.leading, Spacing.small)
                .frame(maxWidth: .infinity, alignment: .trailing)
            Text(verbatim: "")
        }
        .atlasTextStyle(.subheadline)
        .fontWeight(.semibold)
        .foregroundStyle(Palette.label2)
        .padding(.vertical, Metrics.wordHeaderPadding)
        .accessibilityHidden(true)
    }
}
