//
//  AppleWaitLine.swift
//  Atlas
//

import SwiftUI

/// The one sentence over a page's grey rows while Apple asks for fewer
/// requests (README-DS §35): a clock and the words, in the secondary
/// label. No fill, no colour, no button. VoiceOver hears it from the grey
/// rows themselves (`LoadingSkeletonModifier`).
struct AppleWaitLine: View {
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
            Image(systemName: "clock")
                .font(.system(size: Metrics.appleWaitSymbol))
            Text(text)
                .atlasTextStyle(.body)
        }
        .foregroundStyle(Palette.label2)
        .padding(.vertical, Spacing.tiny)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityHidden(true)
    }
}

#Preview {
    AppleWaitLine(text: "Paused: Apple asked for fewer requests. Resumes in about a minute.")
        .padding()
        .frame(width: 600)
}
