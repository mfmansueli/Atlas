//
//  ScreenshotNumberBadge.swift
//  Atlas
//

import SwiftUI

/// A screenshot's number on its thumbnail: at the top left, or at the bottom
/// centre on Apple Watch, where the top has the clock.
struct ScreenshotNumberBadge: View {
    let number: Int

    var body: some View {
        Text(number, format: .number)
            .font(.subheadline.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(.white)
            .padding(.horizontal, Spacing.xxSmall)
            .frame(minWidth: Metrics.screenshotNumberHeight, minHeight: Metrics.screenshotNumberHeight)
            .background(.black.opacity(0.72), in: Capsule())
            .accessibilityHidden(true)
    }
}
