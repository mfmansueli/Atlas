//
//  AtlasMarkGeometry+Welcome.swift
//  Atlas
//

import CoreGraphics

extension AtlasMarkGeometry {
    /// What only the welcome header's moving mark draws (board 45 and the
    /// icon board, 26 Nov): the tiles that ride the band, the second
    /// meridian and the star's halo. Same 1024 units; everything else comes
    /// from the icon's own numbers.
    enum Welcome {
        /// A tile on the band: 46 × 40, corner radius 13, #2F97FA, centred
        /// on its place along the band.
        static let tileSize = CGSize(width: 46, height: 40)
        static let tileCornerRadius: CGFloat = 13
        static let tileColor = RGB(hex: 0x2F97FA)
        /// Tiles on the band's back half: dimmed, and hidden by the globe
        /// (they show only outside `backHalvesOutside`, as the back halves).
        static let backTileOpacity: CGFloat = 0.6

        /// The second meridian, a quarter turn behind the first: thinner
        /// (the first keeps the icon's `meridianWidth`) and at 45% of the
        /// opacity the turn gives it.
        static let secondMeridianWidth: CGFloat = 16
        static let secondMeridianOpacity: CGFloat = 0.45

        /// The glow that opens behind the star when it glints: a white
        /// radial gradient of r 170 on `starCenter`, 95% → 40% at 0.3 → 0.
        static let haloRadius: CGFloat = 170
        static let haloStops: [(location: CGFloat, opacity: CGFloat)] = [(0, 0.95), (0.3, 0.4), (1, 0)]
    }
}
