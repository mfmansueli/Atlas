//
//  OverviewVersionTrack.swift
//  Atlas
//

import SwiftUI

/// The version's three steps with a line between: what's done, where it
/// is, what's left. Narrow, each step's name goes under its circle.
struct OverviewVersionTrack: View {
    let steps: [OverviewVersionStep]
    let version: String
    var isNarrow = false

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        HStack(alignment: isNarrow ? .top : .center, spacing: Spacing.small) {
            ForEach(steps) { step in
                if step.id != steps.first?.id {
                    line(after: steps.first { $0.id == step.id - 1 })
                }
                self.step(step)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(String(localized: "Version \(version), step by step", comment: "kind:accessibility-label · the version card’s three steps")))
        .accessibilityIdentifier("overview.version.track")
    }

    private func step(_ step: OverviewVersionStep) -> some View {
        HStack(alignment: isNarrow ? .top : .center, spacing: Spacing.xSmall) {
            circle(step)
            Text(step.title)
                .atlasTextStyle(.callout)
                .fontWeight(isEmphasized(step) ? .semibold : .regular)
                .foregroundStyle(titleColor(step))
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(step.accessibilityText))
        .accessibilityIdentifier("overview.version.step.\(step.id)")
    }

    private func circle(_ step: OverviewVersionStep) -> some View {
        ZStack {
            Circle().fill(fill(step))
            if step.state == .upcoming, contrast == .increased {
                Circle().strokeBorder(Palette.label2, lineWidth: 1)
            }
            Group {
                switch step.state {
                case .done: Image(systemName: "checkmark")
                case .rejected: Text(verbatim: "!")
                case .current, .upcoming: Text(verbatim: "\(step.id)")
                }
            }
            .atlasTextStyle(.subheadline)
            .fontWeight(.semibold)
            .monospacedDigit()
            .foregroundStyle(step.state == .upcoming ? Palette.label2 : Palette.raised)
        }
        .frame(width: Metrics.overviewStepSize, height: Metrics.overviewStepSize)
        .accessibilityHidden(true)
    }

    private func line(after step: OverviewVersionStep?) -> some View {
        Capsule()
            .fill(step?.state == .done ? Palette.ok : Palette.fill3)
            .frame(width: isNarrow ? Metrics.overviewStepLineNarrow : Metrics.overviewStepLine, height: Metrics.overviewStepLineThickness)
            .frame(height: Metrics.overviewStepSize)
            .accessibilityHidden(true)
    }

    private func fill(_ step: OverviewVersionStep) -> Color {
        switch step.state {
        case .done: Palette.ok
        case .current: Palette.label
        case .rejected: Palette.err
        case .upcoming: Palette.fill2
        }
    }

    private func isEmphasized(_ step: OverviewVersionStep) -> Bool {
        step.state == .current || step.state == .rejected
    }

    private func titleColor(_ step: OverviewVersionStep) -> Color {
        switch step.state {
        case .current: Palette.label
        case .rejected: Palette.err
        case .done, .upcoming: Palette.label2
        }
    }
}
