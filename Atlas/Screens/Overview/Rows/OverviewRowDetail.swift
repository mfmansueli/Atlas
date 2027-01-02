//
//  OverviewRowDetail.swift
//  Atlas
//

import SwiftUI

/// What an Overview row says once it's open: why, what happens next, one
/// action, "Not Now", who brought it, and Apple's own words on demand.
struct OverviewRowDetail: View {
    let id: OverviewRowContent.ID
    let detail: OverviewRowContent.Detail
    let tone: NextUpLeadTone
    var isBusy = false
    let onPerform: (OverviewRowAction) -> Void
    var onPutOff: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            if let why = detail.why {
                Text(why)
                    .atlasTextStyle(.body)
                    .accessibilityIdentifier("overview.row.\(id).why")
            }
            if let next = detail.next {
                Text(next)
                    .atlasTextStyle(.body)
                    .foregroundStyle(Palette.label2)
                    .accessibilityIdentifier("overview.row.\(id).next")
            }
            if let more = detail.more {
                Text(more)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .accessibilityIdentifier("overview.row.\(id).more")
            }
            if hasFooter { footer }
            if let details = detail.details { SuggestionDetailsDisclosure(details: details) }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: Metrics.overviewDetailWidth, alignment: .leading)
        .accessibilityElement(children: .contain)
    }

    private var hasFooter: Bool {
        detail.action != nil || detail.canPutOff || detail.source != nil
    }

    /// The buttons first; who brought it goes under them when the page is
    /// narrow.
    private var footer: some View {
        FlowLayout(spacing: Spacing.medium) {
            if let title = detail.actionTitle, let action = detail.action {
                Group {
                    if detail.startsAssistant {
                        Button { onPerform(action) } label: { AIStartLabel(title) }
                            .secondaryButton()
                    } else {
                        Button(title) { onPerform(action) }
                            .rowActionButton()
                    }
                }
                .disabled(isBusy)
                .accessibilityIdentifier("overview.row.\(id).action")
            }
            if detail.canPutOff {
                Button(String(localized: "Not Now"), action: onPutOff)
                    .plainButton()
                    .accessibilityIdentifier("overview.row.\(id).notNow")
            }
            if let source = detail.source {
                HStack(spacing: Spacing.xxSmall) {
                    if source.assistant != nil {
                        Image(systemName: "sparkles")
                            .foregroundStyle(Palette.ai)
                            .accessibilityHidden(true)
                    }
                    Text(source.text)
                        .foregroundStyle(Palette.label2)
                }
                .atlasTextStyle(.callout)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("overview.row.\(id).source")
            }
        }
        .padding(.top, Spacing.xxSmall)
    }
}
