//
//  ChartBalloonSurface.swift
//  Atlas
//

import SwiftUI

/// A chart tooltip's surface: the toast's, with 12 pt corners (README-DS
/// §37). It only shows something, so the pointer goes through it to the
/// chart.
struct ChartBalloonSurface: ViewModifier {
    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: Radius.card, style: .continuous) }

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, Spacing.medium)
            .padding(.vertical, Spacing.small)
            .background(Palette.raised, in: shape)
            .overlay { shape.strokeBorder(Palette.separator2, lineWidth: 0.5) }
            .depth(.popover)
            .allowsHitTesting(false)
    }
}
