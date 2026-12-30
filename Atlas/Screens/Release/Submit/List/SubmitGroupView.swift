//
//  SubmitGroupView.swift
//  Atlas
//

import SwiftUI

/// A group of the Submit sheet's list: its title, and its rows with a line
/// between them.
struct SubmitGroupView: View {
    let group: SubmitGroup
    /// Nothing follows it, so no line closes it.
    var isLast = false
    let perform: (SubmitAction) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let title = group.title {
                Text(title)
                    .atlasTextStyle(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.label2)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("submit.group.\(group.id)")
            }
            ForEach(group.rows) { row in
                SubmitRowView(row: row, perform: perform)
                    .id(row.id)
                if !isLast || row.id != group.rows.last?.id { Divider() }
            }
        }
    }
}
