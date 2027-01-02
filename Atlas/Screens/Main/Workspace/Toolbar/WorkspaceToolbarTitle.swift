//
//  WorkspaceToolbarTitle.swift
//  Atlas
//

import SwiftUI

/// The section's title in the toolbar, over its state: “32 suggestions in
/// 6 languages · 3 not pushed”. The not-pushed count is a link that opens
/// Review & Push showing only this section. When the last Refresh went
/// wrong, the line ends with what happened (`RefreshStatusLine`:
/// “Couldn’t update · Details…”, “Offline · from 14:32”, “View only”). It
/// replaces the title row the pages had under the toolbar. The ? beside
/// the title opens the section's Help article.
struct WorkspaceToolbarTitle: View {
    let title: String
    let status: WorkspaceSectionStatus
    /// The most it may take, so the toolbar's actions keep their place at
    /// the trailing edge (`WorkspaceToolbarLayout.titleRoom`); nil, as
    /// wide as it wants up to its cap.
    var maxWidth: CGFloat?
    /// The window's Refresh, whose problems end the status line.
    var refresh: RefreshState = .idle
    /// Details… after “Couldn’t update”.
    var onRefreshDetails: () -> Void = {}
    /// “3 not pushed”: Review & Push for this section.
    let onNotPushed: () -> Void
    /// The Sample App with the sidebar hidden: its mark follows the title.
    var showsSampleMark = false

    var body: some View {
        texts
            .frame(maxWidth: maxWidth, alignment: .leading)
            // Its whole width, up to the room it has: a status that grows
            // after the toolbar sized the item (“Nothing waiting” once
            // Pricing has read its products, the version once read) widens
            // the item. Squeezed, it truncates in its place rather than
            // spilling under the sidebar button.
            .toolbarItemFit([title, status.text, refreshText, maxWidth.map { "\(Int($0))" } ?? ""])
            // As wide as it wants, measured out of sight, so the toolbar
            // knows how much it would truncate.
            .background {
                texts
                    .fixedSize()
                    .hidden()
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                    .reportsToolbarRoom(.title)
            }
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: Spacing.xxSmall) {
                Text(title)
                    .font(.title3.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("workspace.title")
                if showsSampleMark {
                    SampleMark()
                        .frame(height: 0)
                }
                SectionHelpButton(section: status.section)
                    // A 24 pt hit area in a two-line title: it overhangs
                    // the line rather than heightening it.
                    .frame(height: 0)
            }
            .frame(maxWidth: WorkspaceToolbarLayout.maxTitleWidth(isWaiting: status.wait != nil), alignment: .leading)
            HStack(spacing: 0) {
                // The Overview's line says it already.
                if showsSampleMark, status.section != .overview {
                    Text(verbatim: "\(SampleText.madeUp) · ")
                        .foregroundStyle(Palette.label2)
                }
                if let leading = status.leadingText {
                    Text(leading)
                        .foregroundStyle(Palette.label2)
                        .accessibilityLabel(Text(status.wait?.spoken ?? leading))
                        .help(status.wait?.text ?? "")
                }
                if let notPushed = status.notPushedText {
                    if status.leadingText != nil {
                        Text(verbatim: " · ")
                            .foregroundStyle(Palette.label2)
                            .accessibilityHidden(true)
                    }
                    Button(notPushed, action: onNotPushed)
                        .buttonStyle(.link)
                        .underline()
                        .help("Review & Push, only \(title)")
                        .accessibilityIdentifier("workspace.notPushed")
                }
                if status.leadingText == nil, status.notPushedText == nil {
                    Text(status.text)
                        .foregroundStyle(Palette.label2)
                }
                // A wait for Apple isn't a Refresh that went wrong.
                if status.wait == nil, refresh.needsStatusLine {
                    Text(verbatim: " · ")
                        .foregroundStyle(Palette.label2)
                        .accessibilityHidden(true)
                    RefreshStatusLine(state: refresh, onDetails: onRefreshDetails)
                        // The section's own words truncate first.
                        .layoutPriority(1)
                }
            }
            .font(.subheadline)
            .frame(maxWidth: WorkspaceToolbarLayout.maxTitleWidth(isWaiting: status.wait != nil), alignment: .leading)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("workspace.status")
        }
        .lineLimit(1)
        .truncationMode(.tail)
    }

    /// What the status line's end says, so the item regrows when it changes.
    private var refreshText: String {
        RefreshText(now: .now).statusLine(refresh) ?? ""
    }
}

#Preview {
    WorkspaceToolbarTitle(
        title: "Store Page", status: WorkspaceSectionStatus(section: .storePage, waiting: 32, notPushed: 3)
    ) {}
        .padding()
}
