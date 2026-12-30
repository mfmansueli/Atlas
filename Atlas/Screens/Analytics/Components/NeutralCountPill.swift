//
//  NeutralCountPill.swift
//  Atlas
//

import SwiftUI

/// A gray count: new findings to read. Purple stays for suggestions to
/// accept. White on an accent-filled row, like `Pill`.
struct NeutralCountPill: View {
    let count: Int

    @Environment(\.backgroundProminence) private var prominence

    var body: some View {
        Text(count > 99 ? "99+" : "\(count)")
            .font(.footnote.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(CountBadgeTone.neutral.foreground(onSelection: onSelection))
            .padding(.horizontal, 5)
            .frame(minWidth: 16, minHeight: 16)
            .background(CountBadgeTone.neutral.background(onSelection: onSelection), in: Capsule())
            .accessibilityHidden(true)
    }

    private var onSelection: Bool { prominence == .increased }
}
