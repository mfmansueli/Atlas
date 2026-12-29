//
//  OverviewRowList.swift
//  Atlas
//

import SwiftUI

/// Overview rows one under the other, a hairline between two. One row is
/// open at a time on the whole page.
struct OverviewRowList: View {
    let rows: [OverviewRowContent]
    @Binding var openRow: OverviewRowContent.ID?
    var isBusy = false
    let onPerform: (OverviewRowAction) -> Void
    var onPutOff: (OverviewRowContent) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(rows) { row in
                if row.id != rows.first?.id { Divider() }
                OverviewRow(
                    content: row, isOpen: openRow == row.id, isBusy: isBusy,
                    onToggle: { openRow = openRow == row.id ? nil : row.id },
                    onPerform: onPerform,
                    onPutOff: { onPutOff(row) }
                )
            }
        }
    }
}
