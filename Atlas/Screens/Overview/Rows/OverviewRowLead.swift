//
//  OverviewRowLead.swift
//  Atlas
//

import SwiftUI

/// The round 26 pt lead of an Overview row: what it's about, or the step's
/// place in the grow plan. Purple only when the assistant brought it.
struct OverviewRowLead: View {
    let tone: NextUpLeadTone
    let lead: OverviewRowContent.Lead

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Group {
            switch lead {
            case let .symbol(name):
                Image(systemName: name)
                    .font(.system(size: Metrics.overviewLeadSymbol, weight: .medium))
            case let .number(number):
                Text(verbatim: "\(number)")
                    .atlasTextStyle(.callout)
                    .fontWeight(.semibold)
                    .monospacedDigit()
            }
        }
        .foregroundStyle(tone.foreground)
        .frame(width: Metrics.overviewLeadSize, height: Metrics.overviewLeadSize)
        .background(tone.background, in: Circle())
        .overlay {
            if let edge = tone.edge(increasedContrast: contrast == .increased) {
                Circle().strokeBorder(edge, lineWidth: 1)
            }
        }
        .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: Spacing.small) {
        OverviewRowLead(tone: .warn, lead: .symbol("questionmark.circle"))
        OverviewRowLead(tone: .ok, lead: .symbol("checkmark"))
        OverviewRowLead(tone: .neutral, lead: .symbol("tag"))
        OverviewRowLead(tone: .ai, lead: .number(1))
    }
    .padding()
}
