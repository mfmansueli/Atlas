//
//  SampleMark.swift
//  Atlas
//

import SwiftUI

/// "Sample" (README-DS §29): the neutral mark on the sidebar's app card,
/// or after the page's title while the sidebar is hidden, so a picture of
/// any page says what it is.
struct SampleMark: View {
    var body: some View {
        Text(SampleText.mark)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Palette.label2)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 5)
            .frame(height: Metrics.sampleMarkHeight)
            .background(Palette.fill3, in: shape)
            .overlay(shape.strokeBorder(Palette.separator, lineWidth: 0.5))
            .accessibilityLabel(Text(SampleText.markSpoken))
            .accessibilityIdentifier("sample.mark")
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Radius.sampleMark, style: .continuous) }
}

#Preview {
    SampleMark().padding()
}
