//
//  AtlasIconGradient.swift
//  Atlas
//

import SwiftUI

/// The app icon's background, top to bottom, as `Atlas.icon` fills it:
/// bright blue in light appearance, a deeper blue in dark
/// (`AtlasMarkGeometry`'s colours). For the places that draw the icon
/// themselves.
enum AtlasIconGradient {
    /// #1FC2FF → #0A5CF2.
    static let light = [color(AtlasMarkGeometry.backgroundLight.top), color(AtlasMarkGeometry.backgroundLight.bottom)]

    /// #1590E8 → #0A3FB8.
    static let dark = [color(AtlasMarkGeometry.backgroundDark.top), color(AtlasMarkGeometry.backgroundDark.bottom)]

    static func colors(for colorScheme: ColorScheme) -> [Color] {
        colorScheme == .dark ? dark : light
    }

    private static func color(_ rgb: AtlasMarkGeometry.RGB) -> Color {
        Color(.sRGB, red: Double(rgb.red), green: Double(rgb.green), blue: Double(rgb.blue))
    }
}
