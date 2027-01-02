//
//  SubmitBuildPage.swift
//  Atlas
//

import SwiftUI

/// "Build for 1.4": the newest one Apple processed comes chosen; the ones
/// that can't go say why, with Apple's own words under Details.
struct SubmitBuildPage: View {
    @Bindable var model: SubmitSheetModel

    var body: some View {
        SubmitPage(
            title: String(localized: "Build for \(model.release.versionString)", comment: "kind:sheet-title · Submit sheet, choosing the version’s build"),
            sentence: String(localized: "The one Apple reviews, and people get.", comment: "kind:description · Submit sheet, choosing the version’s build"),
            footer: model.release.isRefreshingBuilds ? LoadingCopy.builds.line ?? LoadingCopy.builds.spoken : ""
        ) {
            VStack(spacing: 0) {
                ForEach(rows) { row in
                    if row.id != rows.first?.id { Divider() }
                    SubmitChoiceRow(
                        title: row.title, detail: row.detail, isSelected: row.canBeChosen && model.buildID == row.buildID, isEnabled: row.canBeChosen,
                        identifier: row.identifier
                    ) { model.buildID = row.buildID }
                    if let details = row.details {
                        SuggestionDetailsDisclosure(details: details)
                            .padding(.leading, Metrics.questionRadioSize + Spacing.medium)
                            .padding(.bottom, Spacing.small)
                            .accessibilityElement(children: .contain)
                            .accessibilityLabel(Text(row.title))
                    }
                }
            }
        } buttons: {
            SubmitChoiceButtons(
                model: model, title: String(localized: "Use This Build", comment: "kind:button · Submit sheet, choosing the version’s build"),
                isEnabled: rows.contains { $0.canBeChosen && $0.buildID == model.buildID }
            ) { model.useBuild() }
        }
    }

    private var rows: [SubmitBuildRow] {
        guard let status = model.release.status else { return [] }
        return SubmitBuildRow.rows(status.tries, version: model.release.versionString, now: model.release.now())
    }
}
