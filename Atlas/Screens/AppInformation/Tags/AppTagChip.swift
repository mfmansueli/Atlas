//
//  AppTagChip.swift
//  Atlas
//

import SwiftUI

/// A tag as the App Store shows it: Apple's word on a small outlined
/// capsule.
struct AppTagChip: View {
    let name: String

    var body: some View {
        Text(verbatim: name)
            .atlasTextStyle(.subheadline)
            .foregroundStyle(Palette.label)
            .lineLimit(1)
            .padding(.horizontal, Spacing.small)
            .frame(height: Metrics.appTagChipHeight)
            .background(Palette.fill1, in: Capsule())
            .overlay(Capsule().strokeBorder(Palette.separator, lineWidth: 0.5))
    }
}

#Preview {
    HStack {
        AppTagChip(name: "Journaling")
        AppTagChip(name: "Mood Tracking")
    }
    .padding()
}
