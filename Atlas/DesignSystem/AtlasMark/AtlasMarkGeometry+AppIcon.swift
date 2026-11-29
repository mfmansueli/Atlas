//
//  AtlasMarkGeometry+AppIcon.swift
//  Atlas
//

import CoreGraphics

extension AtlasMarkGeometry {
    /// The app icon where Atlas shows it at a size of its own: the small
    /// tile beside its notes (board 46, "Atlas is still running"), and the
    /// sizes the DEBUG scene `icon-final` compares with the built icon.
    enum AppIcon {
        /// The note's tile: the icon's blue, 34 pt, its corners 9 pt round.
        static let noteTileSide: CGFloat = 34
        static let noteTileCornerRadius: CGFloat = 9
        /// The white glyph on it, drawn 26 pt across (the icon's 1024
        /// square at 26 pt, so the mark keeps the icon's own margins).
        static let noteGlyphSide: CGFloat = 26

        /// The sizes `icon-final` draws, smallest first, in points.
        static let previewSides: [CGFloat] = [26, 64, 256, 1024]
    }
}
