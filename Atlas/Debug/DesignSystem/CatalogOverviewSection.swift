//
//  CatalogOverviewSection.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// README-DS §19, the Overview's parts (board 105): the version card with
/// a row open, the number tiles, the lower list as a plan and one of
/// Apple's questions.
struct CatalogOverviewSection: View {
    @State private var openRisk: OverviewRowContent.ID?
    @State private var openStep: OverviewRowContent.ID?
    @State private var choice: OverviewQuestion.Choice.ID?

    var body: some View {
        CatalogSection(
            title: "Overview",
            note: "Can I submit, how is the app doing, what can I do when I have time: README-DS §19, drawn by the page’s own views."
        ) {
            VStack(alignment: .leading, spacing: Spacing.xLarge) {
                OverviewVersionCard(
                    content: Self.version, version: OverviewDebugData.version, isNarrow: false, isBusy: false, error: nil, openRow: $openRisk,
                    onButton: { _ in }, onRow: { _ in }, onPutOff: { _ in }, notice: { EmptyView() }
                )
                HStack(alignment: .top, spacing: Spacing.medium) {
                    ForEach(Self.tiles) { tile in OverviewNumberTile(content: tile, isNarrow: false) {} }
                }
                .fixedSize(horizontal: false, vertical: true)
                Card(padding: 0) {
                    OverviewRowList(rows: Self.steps, openRow: $openStep, onPerform: { _ in })
                        .padding(.horizontal, Spacing.xLarge)
                        .padding(.vertical, Spacing.xxSmall)
                }
                VStack(spacing: Spacing.small) {
                    ForEach(Self.question.choices) { answer in
                        QuestionChoiceRow(choice: answer, isSelected: choice == answer.id) { choice = answer.id }
                    }
                }
                .frame(maxWidth: Metrics.questionSheetWidth)
            }
            .frame(maxWidth: Metrics.overviewPageWidth)
        }
    }

    private static var version: OverviewVersionContent {
        var facts = OverviewVersionFacts(
            appName: OverviewDebugData.appName, version: OverviewDebugData.version, liveVersion: OverviewDebugData.liveVersion, phase: .prepare,
            now: OverviewDebugData.now
        )
        facts.risks = [OverviewDebugData.whatsNewRisk, OverviewDebugData.linkRisk]
        facts.primaryLocale = "en-US"
        return OverviewVersionBuilder(facts: facts).content()
    }

    private static let tiles = [
        OverviewNumberTileContent(kind: .downloads, value: "28", caption: "Half came from App Store search"),
        OverviewNumberTileContent(kind: .pageOpens, value: "7%", oldValue: "14%", warning: "Fell by half", caption: "since the new screenshots"),
        OverviewNumberTileContent(kind: .trials, value: "0 of 28", caption: "people who downloaded Lumen Journal"),
    ]

    private static let steps = OverviewPlanRows(plan: OverviewDebugData.plan(isUnderWay: true)).rows

    private static let question = OverviewQuestionBuilder(appName: OverviewDebugData.appName).question(.sharedLocation)
}
#endif
