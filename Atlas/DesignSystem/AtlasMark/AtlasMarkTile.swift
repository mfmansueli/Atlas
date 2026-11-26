//
//  AtlasMarkTile.swift
//  Atlas
//

import SwiftUI

/// The app icon small, as Atlas's notes show it (board 46): the icon's
/// blue on a rounded tile, light or deeper in dark appearance, with the
/// white glyph drawn from `AtlasMarkGeometry` on it. Decorative: the
/// note beside it says it's Atlas.
struct AtlasMarkTile: View {
    typealias Sizes = AtlasMarkGeometry.AppIcon

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        RoundedRectangle(cornerRadius: Sizes.noteTileCornerRadius, style: .continuous)
            .fill(LinearGradient(colors: AtlasIconGradient.colors(for: colorScheme), startPoint: .top, endPoint: .bottom))
            .frame(width: Sizes.noteTileSide, height: Sizes.noteTileSide)
            .overlay {
                AtlasIconPreview(showsBackground: false)
                    .frame(width: Sizes.noteGlyphSide, height: Sizes.noteGlyphSide)
            }
            .accessibilityHidden(true)
    }
}

#Preview("Light and dark") {
    HStack(spacing: Spacing.large) {
        AtlasMarkTile()
        AtlasMarkTile().environment(\.colorScheme, .dark)
    }
    .padding(Spacing.large)
}
