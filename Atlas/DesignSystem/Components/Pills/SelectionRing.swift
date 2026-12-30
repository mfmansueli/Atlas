//
//  SelectionRing.swift
//  Atlas
//

import SwiftUI

/// A light edge round a filled badge on an accent-filled row or button, so
/// purple or amber doesn't run into the blue (README-DS §5, the count on
/// Accept All). Nothing on any other background.
struct SelectionRing<Outline: InsettableShape>: ViewModifier {
    let shape: Outline
    /// Off for a badge that is white itself there.
    var isShown = true

    @Environment(\.backgroundProminence) private var prominence
    @Environment(\.colorSchemeContrast) private var contrast

    private static var lineWidth: CGFloat { 1.5 }

    func body(content: Content) -> some View {
        content.overlay {
            if isShown, prominence == .increased {
                shape.inset(by: -Self.lineWidth / 2)
                    .stroke(Color.white.opacity(contrast == .increased ? 1 : 0.6), lineWidth: Self.lineWidth)
            }
        }
    }
}
