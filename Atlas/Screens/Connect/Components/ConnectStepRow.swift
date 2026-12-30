//
//  ConnectStepRow.swift
//  Atlas
//

import SwiftUI

/// One numbered step of making a key: the number in a blue circle, then
/// what to do in App Store Connect.
struct ConnectStepRow: View {
    let number: Int
    let step: Text

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            Text(verbatim: "\(number)")
                .atlasTextStyle(.callout)
                .fontWeight(.bold)
                .monospacedDigit()
                .foregroundStyle(Palette.accentText)
                .frame(width: Metrics.symbolColumn, height: Metrics.symbolColumn)
                .background(Palette.accentTint, in: Circle())
                .accessibilityHidden(true)
            step
                .atlasTextStyle(.body)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }
}
