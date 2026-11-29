//
//  NextUpItem.swift
//  Atlas
//

import SwiftUI

/// One row of Next up (README-DS §18.3, board 97), and the row every Loop
/// list shares (Results, a grow plan's steps): the 22 pt lead tinted by
/// its state · the title in Headline (≤ 8 words, result first) with its
/// pills · the why in Callout label2 (≤ 110 characters, one number) ·
/// anything below it (a gloss, an expected line, details) · one action at
/// the trailing edge. Only the list's first item may use a Primary
/// button; the rest use row actions or the AI button (§4).
///
/// The caller gives the VoiceOver label (“1.2.2 can’t be submitted, 4
/// answers. Blocks App Review.”); the action stays its own element.
struct NextUpItem<Pills: View, Below: View, Action: View>: View {
    let lead: NextUpLead
    let title: String
    var why: String?
    @ViewBuilder let pills: () -> Pills
    @ViewBuilder let below: () -> Below
    @ViewBuilder let action: () -> Action

    /// A grow plan's step being written sweeps its title (§7 Working).
    @Environment(\.nextUpTitleSweeps) private var titleSweeps

    init(
        lead: NextUpLead,
        title: String,
        why: String? = nil,
        @ViewBuilder pills: @escaping () -> Pills,
        @ViewBuilder below: @escaping () -> Below,
        @ViewBuilder action: @escaping () -> Action
    ) {
        self.lead = lead
        self.title = title
        self.why = why
        self.pills = pills
        self.below = below
        self.action = action
    }

    var body: some View {
        HStack(alignment: .top, spacing: Spacing.medium) {
            lead
            VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                FlowLayout(spacing: Spacing.xSmall) {
                    Text(title)
                        .atlasTextStyle(.headline)
                        .fixedSize(horizontal: false, vertical: true)
                        .aiSweep(titleSweeps)
                    pills()
                }
                if let why {
                    Text(why)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                below()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: Spacing.xSmall) {
                action()
            }
            .fixedSize()
        }
        .padding(.vertical, Spacing.medium)
        .frame(minHeight: Metrics.loopRowMinHeight, alignment: .top)
        .accessibilityElement(children: .contain)
    }
}

extension NextUpItem where Below == EmptyView {
    init(
        lead: NextUpLead,
        title: String,
        why: String? = nil,
        @ViewBuilder pills: @escaping () -> Pills,
        @ViewBuilder action: @escaping () -> Action
    ) {
        self.init(lead: lead, title: title, why: why, pills: pills, below: { EmptyView() }, action: action)
    }
}

extension NextUpItem where Pills == EmptyView, Below == EmptyView {
    init(lead: NextUpLead, title: String, why: String? = nil, @ViewBuilder action: @escaping () -> Action) {
        self.init(lead: lead, title: title, why: why, pills: { EmptyView() }, below: { EmptyView() }, action: action)
    }
}

extension EnvironmentValues {
    /// Whether the NextUpItems inside sweep their titles: the step an
    /// assistant is writing (`PlanStep` sets it).
    @Entry var nextUpTitleSweeps = false
}

extension View {
    /// The focus ring around the item the tour's last tip points at
    /// (board 102: Next up's first item, ringed).
    func nextUpFocusRing(_ isRinged: Bool) -> some View {
        padding(.horizontal, isRinged ? Spacing.small : 0)
            .overlay {
                if isRinged {
                    RoundedRectangle(cornerRadius: Radius.banner, style: .continuous)
                        .strokeBorder(Palette.focusRing, lineWidth: Metrics.loopFocusRing)
                        .allowsHitTesting(false)
                }
            }
    }
}

#Preview {
    VStack(spacing: 0) {
        NextUpItem(
            lead: NextUpLead(tone: .warn, systemImage: "exclamationmark.triangle.fill"),
            title: "1.2.2 can’t be submitted",
            why: "3 Age Rating questions and App Compliance have no answer yet."
        ) {
            Pill(text: "4 answers", style: .warning)
        } action: {
            Button("Answer…") {}.primaryButton()
        }
        .nextUpFocusRing(true)
        Divider()
        NextUpItem(lead: NextUpLead(tone: .ai, systemImage: "sparkles"), title: "What’s New names 1.2.1 in 14 languages") {
            Button("Accept All 14") {}.rowActionButton()
        }
    }
    .padding()
    .frame(width: 620)
}
