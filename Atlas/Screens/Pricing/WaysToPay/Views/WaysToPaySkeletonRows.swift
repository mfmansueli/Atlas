//
//  WaysToPaySkeletonRows.swift
//  Atlas
//

import SwiftUI

/// Grey lines where a card's prices will be.
struct WaysToPaySkeletonRows: View {
    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            SkeletonLine(fraction: 0.7)
            SkeletonLine(fraction: 0.5)
        }
        .accessibilityElement()
        .accessibilityLabel(Text("Reading ways to pay", comment: "kind:accessibility-label"))
    }
}
