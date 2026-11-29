//
//  AtlasIconPreview.swift
//  Atlas
//

import SwiftUI

/// The still app icon drawn from `AtlasMarkGeometry` (flat, without Icon
/// Composer's glass), in the current appearance: for previews, the design
/// catalog and the pixel check against `Atlas-1024.png`.
struct AtlasIconPreview: View {
    /// Draws the background too; false for the mark alone on a blue of the
    /// caller's.
    var showsBackground = true

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Canvas { context, size in
            context.withCGContext { cgContext in
                let side = min(size.width, size.height)
                cgContext.translateBy(x: size.width / 2, y: size.height / 2)
                cgContext.scaleBy(x: side / AtlasMarkGeometry.canvas, y: side / AtlasMarkGeometry.canvas)
                AtlasIconDrawing.drawInIconSpace(cgContext, isDark: colorScheme == .dark, background: showsBackground)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel(Text("Atlas icon", comment: "kind:label · the app icon drawn in place"))
        .accessibilityAddTraits(.isImage)
    }
}

#Preview("Light and dark") {
    HStack(spacing: 24) {
        AtlasIconPreview().frame(width: 256, height: 256)
        AtlasIconPreview().frame(width: 256, height: 256).environment(\.colorScheme, .dark)
    }
    .padding(24)
}
