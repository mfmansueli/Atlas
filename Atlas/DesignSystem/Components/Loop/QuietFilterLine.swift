//
//  QuietFilterLine.swift
//  Atlas
//

import SwiftUI

/// The one quiet line that says Atlas leaves something out of its totals
/// (README-DS §18.2, board 96): “Italy left out · Include Again”. The eye
/// symbol and the text in Callout label2, then a Plain button. It stays
/// until the person includes it again; never a banner.
struct QuietFilterLine: View {
    /// What's left out, e.g. “Italy left out”.
    let text: String
    var actionTitle = String(localized: "Include Again", comment: "kind:button")
    let action: () -> Void

    var body: some View {
        HStack(spacing: Spacing.xSmall) {
            Image(systemName: "eye")
                .accessibilityHidden(true)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
            Text(verbatim: "·")
                .accessibilityHidden(true)
            Button(actionTitle, action: action)
                .plainButton()
                .accessibilityIdentifier("quietFilter.include")
        }
        .atlasTextStyle(.callout)
        .foregroundStyle(Palette.label2)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("quietFilter.line")
    }
}

#Preview {
    QuietFilterLine(text: "Italy left out") {}
        .padding()
}
