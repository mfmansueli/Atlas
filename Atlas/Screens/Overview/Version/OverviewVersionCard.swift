//
//  OverviewVersionCard.swift
//  Atlas
//

import SwiftUI

/// The top of the Overview: how far the version is, the one thing to do
/// next, and rows only when something is missing (README-DS §19). Its
/// Primary is the page's only filled blue button.
struct OverviewVersionCard<Notice: View>: View {
    let content: OverviewVersionContent
    let isNarrow: Bool
    /// A write is on its way to App Store Connect.
    let isBusy: Bool
    /// Apple refused the last action.
    let error: String?
    @Binding var openRow: OverviewRowContent.ID?
    let onButton: (OverviewVersionButton.Action) -> Void
    let onRow: (OverviewRowAction) -> Void
    let onPutOff: (OverviewRowContent) -> Void
    /// An assistant's proposal for the version, between the header and the
    /// rows.
    @ViewBuilder var notice: () -> Notice

    /// The groups showing every row.
    @State private var openGroups: Set<OverviewRowGroup.ID> = []

    var body: some View {
        Card(padding: 0) {
            card
                .padding(.horizontal, isNarrow ? Spacing.large : Spacing.xLarge)
                .padding(.top, inset)
                .padding(.bottom, content.groups.isEmpty ? inset : Spacing.small)
        }
        .accessibilityIdentifier("overview.version")
    }

    private var inset: CGFloat { isNarrow ? Spacing.large : Metrics.overviewCardPadding }

    private var card: some View {
        VStack(alignment: .leading, spacing: 0) {
            OverviewVersionTrack(steps: content.steps, version: content.version, isNarrow: isNarrow)
                .padding(.bottom, Spacing.large)
            header
            if let error {
                InlineMessage.error(error)
                    .atlasTextStyle(.callout)
                    .padding(.top, Spacing.medium)
                    .accessibilityIdentifier("overview.version.error")
            }
            notice()
            ForEach(content.groups) { group in
                Text(group.title)
                    .atlasTextStyle(.callout)
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, Spacing.large)
                    .padding(.bottom, Spacing.xxSmall)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("overview.version.group.\(group.id)")
                OverviewFoldingRowList(
                    rows: group.rows, shownCount: group.shownCount, id: "version.\(group.id)", showsAll: showsAll(group.id), openRow: $openRow,
                    isBusy: isBusy, onPerform: onRow, onPutOff: onPutOff
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func showsAll(_ id: OverviewRowGroup.ID) -> Binding<Bool> {
        Binding {
            openGroups.contains(id)
        } set: { showsAll in
            if showsAll { openGroups.insert(id) } else { openGroups.remove(id) }
        }
    }

    // MARK: - Header

    @ViewBuilder
    private var header: some View {
        if content.buttons.isEmpty {
            texts
        } else if isNarrow {
            stackedHeader
        } else {
            // Three buttons, or long ones in another language, would leave
            // the title no room beside them.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: Spacing.xLarge) {
                    texts
                        .frame(minWidth: textWidth, idealWidth: textWidth, maxWidth: .infinity)
                    HStack(spacing: Spacing.small) { buttonItems }
                        .fixedSize()
                }
                stackedHeader
            }
        }
    }

    /// The least the title and sentence get beside the buttons.
    private var textWidth: CGFloat { 260 }

    /// The buttons under the texts, on more lines when they need them.
    private var stackedHeader: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            texts
            FlowLayout(spacing: Spacing.small) { buttonItems }
        }
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: Spacing.xxSmall) {
            Text(content.title)
                .atlasTextStyle(.title1)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("overview.version.title")
            Text(content.sentence)
                .atlasTextStyle(.body)
                .foregroundStyle(Palette.label2)
                .accessibilityIdentifier("overview.version.sentence")
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private var buttonItems: some View {
        if isBusy {
            ProgressView()
                .controlSize(.small)
                .accessibilityIdentifier("overview.version.busy")
        }
        ForEach(content.buttons) { button in
            self.button(button)
        }
    }

    @ViewBuilder
    private func button(_ button: OverviewVersionButton) -> some View {
        let view = Button(button.title) { onButton(button.action) }
        Group {
            if button.isPrimary {
                view.primaryButton()
            } else {
                view.secondaryButton()
            }
        }
        .disabled(!button.isEnabled || isBusy)
        .accessibilityIdentifier("overview.version.\(button.id)")
    }
}
