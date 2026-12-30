//
//  MakePictureLabel.swift
//  Atlas
//

import SwiftUI

/// Make the Picture… on its buttons. In Free it has the PRO chip, so the
/// paywall is never a surprise.
struct MakePictureLabel: View {
    let isFree: Bool

    nonisolated static var title: String { String(localized: "Make the Picture…", comment: "kind:button · asks the assistant for a purchase's picture") }

    var body: some View {
        HStack(spacing: Spacing.xxSmall) {
            AIStartLabel(Self.title)
            if isFree { ProChip() }
        }
    }
}

#Preview {
    VStack {
        Button {} label: { MakePictureLabel(isFree: false) }
        Button {} label: { MakePictureLabel(isFree: true) }
    }
    .buttonStyle(.bordered)
    .padding()
}
