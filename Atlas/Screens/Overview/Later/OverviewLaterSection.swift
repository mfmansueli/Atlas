//
//  OverviewLaterSection.swift
//  Atlas
//

import SwiftUI

/// "When you have time": what can help the app, three rows and then Show
/// N More; or the grow plan, in its own order. Hidden when there's nothing.
struct OverviewLaterSection: View {
    let content: OverviewLaterContent
    let isNarrow: Bool
    /// A write or a run is on its way.
    var isBusy = false
    /// The grow plan stopped: its words, over the list from before.
    var planProblem: String?
    @Binding var showsAll: Bool
    @Binding var openRow: OverviewRowContent.ID?
    let onPerform: (OverviewRowAction) -> Void
    let onPutOff: (OverviewRowContent) -> Void
    var onTryPlanAgain: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            OverviewSectionTitle(title: content.title, detail: content.subtitle, id: "later")
            Card(padding: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    if let planProblem { problem(planProblem) }
                    OverviewFoldingRowList(
                        rows: content.rows, shownCount: content.shownCount, id: "later", showsAll: $showsAll, openRow: $openRow, isBusy: isBusy,
                        onPerform: onPerform, onPutOff: onPutOff
                    )
                }
                .padding(.horizontal, isNarrow ? Spacing.large : Spacing.xLarge)
                .padding(.vertical, Spacing.xxSmall)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("overview.later")
    }

    private func problem(_ text: String) -> some View {
        Banner(
            kind: .warning, title: text,
            message: String(localized: "Nothing changed. This is the list from before.", comment: "kind:banner · Overview, after a grow plan stopped"),
            isInline: true
        ) {
            Button(String(localized: "Try Again"), action: onTryPlanAgain)
                .secondaryButton()
                .accessibilityIdentifier("overview.later.tryAgain")
        }
        // Its edges are the rows'.
        .padding(.horizontal, -Spacing.large)
        .padding(.vertical, Spacing.xxSmall)
        .accessibilityIdentifier("overview.later.problem")
    }
}
