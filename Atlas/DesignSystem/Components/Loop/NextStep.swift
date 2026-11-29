//
//  NextStep.swift
//  Atlas
//

import SwiftUI

/// What the person does next, outside Atlas (README-DS §18.6, board 100):
/// “Next: upload a build in Xcode”, on the accent's tint with its symbol in
/// accentText, the title in Headline and an optional line in Callout
/// label2. Blue because it's what you do; it holds no button (the sheet's
/// Primary does it).
struct NextStep: View {
    let title: String
    var text: String?
    var systemImage = "arrow.right.circle"

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.banner, style: .continuous)
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            Image(systemName: systemImage)
                .foregroundStyle(Palette.accentText)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(title)
                    .atlasTextStyle(.headline)
                if let text {
                    Text(text)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small)
        .background(Palette.accentTint, in: shape)
        .overlay {
            if contrast == .increased { shape.strokeBorder(Palette.accentText, lineWidth: 1) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("nextStep")
    }
}

#Preview {
    NextStep(title: "Next: upload a build in Xcode", text: "Atlas watches for build 45 and follows it into Results.")
        .padding()
        .frame(width: 480)
}
