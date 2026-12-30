//
//  ProviderNumberStep.swift
//  Atlas
//

import SwiftUI

/// One of the provider number's steps, numbered in an accent-tint circle.
struct ProviderNumberStep: View {
    let number: Int
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            Text(verbatim: number.formatted())
                .atlasTextStyle(.subheadline)
                .fontWeight(.semibold)
                .monospacedDigit()
                .foregroundStyle(Palette.accentText)
                .frame(width: Metrics.linkStepNumber, height: Metrics.linkStepNumber)
                .background(Palette.accentTint, in: Circle())
            Text(text)
                .atlasTextStyle(.body)
                .lineLimit(2)
        }
        .accessibilityElement(children: .combine)
    }
}
