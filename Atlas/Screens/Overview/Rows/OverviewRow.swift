//
//  OverviewRow.swift
//  Atlas
//

import SwiftUI

/// A row of the version card and of "When you have time": click it to open
/// it in place (why, what happens next, one action), or to go to the
/// section it belongs to.
struct OverviewRow: View {
    let content: OverviewRowContent
    let isOpen: Bool
    /// A write is on its way: the open row's button waits.
    var isBusy = false
    let onToggle: () -> Void
    let onPerform: (OverviewRowAction) -> Void
    var onPutOff: () -> Void = {}

    @State private var isHovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if content.isStatic {
                head
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(content.accessibilityText))
                    .accessibilityIdentifier("overview.row.\(content.id)")
            } else {
                Button(action: press) {
                    head
                        .background(isHovered ? Palette.fill1 : .clear, in: RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .onHover { isHovered = $0 }
                .accessibilityLabel(Text(content.accessibilityText))
                .accessibilityValue(Text(stateText))
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier("overview.row.\(content.id)")
            }
            if isOpen, let detail = content.detail {
                OverviewRowDetail(
                    id: content.id, detail: detail, tone: content.tone, isBusy: isBusy, onPerform: onPerform, onPutOff: onPutOff
                )
                .padding(.leading, Metrics.overviewRowInset + Metrics.overviewLeadSize + Spacing.medium)
                .padding(.trailing, Metrics.overviewRowInset)
                .padding(.bottom, Spacing.medium)
            }
        }
        .padding(.horizontal, -Metrics.overviewRowInset)
    }

    private var head: some View {
        HStack(alignment: .center, spacing: Spacing.medium) {
            OverviewRowLead(tone: content.tone, lead: content.lead)
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(content.title)
                    .atlasTextStyle(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                if let line = content.line {
                    Text(line)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            if !content.isStatic {
                Image(systemName: "chevron.right")
                    .atlasTextStyle(.callout)
                    .fontWeight(.semibold)
                    .foregroundStyle(Palette.label3)
                    .rotationEffect(.degrees(isOpen ? 90 : 0))
                    .animation(reduceMotion ? nil : MotionTiming.fast.animation, value: isOpen)
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, Metrics.overviewRowInset)
        .padding(.vertical, Spacing.small)
    }

    private var stateText: String {
        guard content.detail != nil else { return "" }
        return isOpen
            ? String(localized: "Open", comment: "kind:accessibility-label · an Overview row that shows its details")
            : String(localized: "Closed", comment: "kind:accessibility-label · an Overview row that hides its details")
    }

    private func press() {
        if content.detail != nil {
            onToggle()
        } else if let action = content.action {
            onPerform(action)
        }
    }
}
