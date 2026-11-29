//
//  NextUpLead.swift
//  Atlas
//

import SwiftUI

/// The round 22 pt lead of a NextUpItem or a PlanStep (README-DS §18.3,
/// §18.5): an SF Symbol or a step number, tinted by the item's state.
/// Decoration: the item's title and pills say the same in words.
struct NextUpLead: View {
    let tone: NextUpLeadTone
    private let content: Content

    @Environment(\.colorSchemeContrast) private var contrast

    private enum Content: Hashable {
        case symbol(String)
        case number(Int)
    }

    /// A symbol lead, e.g. `exclamationmark.triangle.fill` for a blocker.
    init(tone: NextUpLeadTone, systemImage: String) {
        self.tone = tone
        content = .symbol(systemImage)
    }

    /// A numbered lead: a plan's steps (ai while suggested).
    init(tone: NextUpLeadTone, number: Int) {
        self.tone = tone
        content = .number(number)
    }

    var body: some View {
        Group {
            switch content {
            case let .symbol(name):
                Image(systemName: name)
                    .font(.system(size: Metrics.loopLeadSymbol, weight: .semibold))
            case let .number(number):
                Text(verbatim: "\(number)")
                    .atlasTextStyle(.subheadline)
                    .fontWeight(.bold)
                    .monospacedDigit()
            }
        }
        .foregroundStyle(tone.foreground)
        .frame(width: Metrics.loopLeadSize, height: Metrics.loopLeadSize)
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
        NextUpLead(tone: .warn, systemImage: "exclamationmark.triangle.fill")
        NextUpLead(tone: .accent, systemImage: "arrow.up.circle")
        NextUpLead(tone: .ai, systemImage: "sparkles")
        NextUpLead(tone: .neutral, systemImage: "doc.text")
        NextUpLead(tone: .ai, number: 1)
        NextUpLead(tone: .ok, systemImage: "checkmark")
    }
    .padding()
}
