//
//  OverviewFoldingRowList.swift
//  Atlas
//

import SwiftUI

/// Overview rows with the rest behind "Show N More" when there are more
/// than `shownCount`.
struct OverviewFoldingRowList: View {
    let rows: [OverviewRowContent]
    /// Rows before "Show N More"; nil shows them all.
    var shownCount: Int?
    /// Names the button for UI tests: "overview.<id>.more".
    let id: String
    @Binding var showsAll: Bool
    @Binding var openRow: OverviewRowContent.ID?
    var isBusy = false
    let onPerform: (OverviewRowAction) -> Void
    var onPutOff: (OverviewRowContent) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            OverviewRowList(rows: shown, openRow: $openRow, isBusy: isBusy, onPerform: onPerform, onPutOff: onPutOff)
            if let shownCount, rows.count > shownCount {
                Divider()
                Button(moreTitle) { showsAll.toggle() }
                    .plainButton()
                    .padding(.vertical, Spacing.small)
                    .accessibilityIdentifier("overview.\(id).more")
            }
        }
    }

    private var shown: [OverviewRowContent] {
        guard let shownCount, !showsAll else { return rows }
        return Array(rows.prefix(shownCount))
    }

    private var moreTitle: String {
        showsAll
            ? String(localized: "Show Less", comment: "kind:button · Overview, back to the first rows")
            : String(localized: "Show \(rows.count - shown.count) More", comment: "kind:button")
    }
}
