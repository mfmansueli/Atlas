//
//  HowSureLabel.swift
//  Atlas
//

import SwiftUI

/// The how-sure meter with its word beside it (“▮▮▯ Fairly sure”), for
/// results and numbers where the word is part of the reading (README-DS
/// §9, §18.4). Suggestion cards keep the bare `HowSureMeter`.
struct HowSureLabel: View {
    let confidence: HowSure
    /// Why, in a line or two: the tooltip's second line.
    var detail: String?

    var body: some View {
        HStack(spacing: Spacing.xxSmall) {
            HowSureMeter(confidence: confidence, detail: detail)
                .accessibilityHidden(true)
            Text(confidence.word)
                .atlasTextStyle(.subheadline)
                .foregroundStyle(Palette.label2)
                .lineLimit(1)
                .fixedSize()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(String(localized: "How sure", comment: "kind:accessibility-label")))
        .accessibilityValue(Text(confidence.word))
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Spacing.small) {
        ForEach(HowSure.allCases, id: \.self) { HowSureLabel(confidence: $0) }
    }
    .padding()
}
