//
//  SampleLinkLine.swift
//  Atlas
//

import SwiftUI

/// "No key yet? Try a Sample App" under Connect's cards.
struct SampleLinkLine: View {
    let onTry: () -> Void

    var body: some View {
        HStack(spacing: Spacing.xxSmall) {
            Text(SampleText.noKeyYet)
                .foregroundStyle(Palette.label2)
            Button(SampleText.tryIt, action: onTry)
                .buttonStyle(.link)
                .accessibilityIdentifier("connect.trySample")
        }
        .font(.callout)
        .frame(maxWidth: .infinity)
    }
}
