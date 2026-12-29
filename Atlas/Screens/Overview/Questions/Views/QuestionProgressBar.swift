//
//  QuestionProgressBar.swift
//  Atlas
//

import SwiftUI

/// One part per question: green once answered, blue on the one you're at.
struct QuestionProgressBar: View {
    enum Part: Hashable {
        case done
        case current
        case open
    }

    let parts: [Part]

    var body: some View {
        HStack(spacing: Spacing.xSmall) {
            ForEach(parts.indices, id: \.self) { index in
                Capsule()
                    .fill(color(parts[index]))
                    .frame(height: Metrics.questionProgressHeight)
            }
        }
        .accessibilityHidden(true)
    }

    private func color(_ part: Part) -> Color {
        switch part {
        case .done: Palette.ok
        case .current: Palette.accent
        case .open: Palette.fill2
        }
    }
}

#Preview {
    QuestionProgressBar(parts: [.done, .current, .open, .open])
        .padding()
        .frame(width: Metrics.questionSheetWidth)
}
