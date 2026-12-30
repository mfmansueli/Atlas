//
//  ProChip.swift
//  Atlas
//

import SwiftUI

/// The small PRO chip on a feature that's part of Pro, shown in Free
/// before it's clicked so the paywall is never a surprise.
struct ProChip: View {
    /// On a filled blue button.
    var isOnAccent = false
    @Environment(\.isSampleApp) private var isSampleApp

    var body: some View {
        Text(verbatim: "PRO")
            .font(.footnote.weight(.bold))
            .kerning(0.4)
            .foregroundStyle(isSampleApp && !isOnAccent ? Palette.label2 : .white)
            .padding(.horizontal, 5)
            .frame(height: 15)
            .background(fill, in: RoundedRectangle(cornerRadius: Radius.flag, style: .continuous))
            .accessibilityLabel(Text("Part of Pro"))
            .accessibilityIdentifier("pro.chip")
    }

    /// Violet offers Pro; in the Sample App the mark only says what's Pro's.
    private var fill: AnyShapeStyle {
        guard isSampleApp else { return AnyShapeStyle(PaywallStyle.gradient) }
        return AnyShapeStyle(isOnAccent ? Palette.sampleProOnAccent : Palette.fill3)
    }
}

#Preview {
    ProChip().padding()
}
