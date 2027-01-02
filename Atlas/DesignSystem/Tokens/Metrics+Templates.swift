//
//  Metrics+Templates.swift
//  Atlas
//

import CoreGraphics

/// Screenshot templates on a landscape screen (README-DS §34, board 119):
/// the gallery's cards, Make Screenshots' looks and its one thing to make.
extension Metrics {
    // MARK: Sheets

    static let templateGallerySize = CGSize(width: 900, height: 720)
    static let templateLookWidth: CGFloat = 820
    static let templateMakeWidth: CGFloat = 720
    static let templateCapturesHeight: CGFloat = 640
    /// The title, the steps and the footer over and under the screens.
    static let templateCapturesChrome: CGFloat = 190
    static let templateLanguagesWidth: CGFloat = 340
    /// What a sheet leaves of a smaller window.
    static let templateSheetMargin = CGSize(width: 40, height: 48)

    // MARK: A card

    static let templateCardRadius: CGFloat = 14
    static let templateCardPadding: CGFloat = 10
    static let templateCardColumnGap: CGFloat = 18
    static let templateShotGap: CGFloat = 6
    static let templateShotRadius: CGFloat = 4

    // MARK: A look

    static let lookTileEdge: CGFloat = 2.5
    static let lookTilePadding: CGFloat = 4
    static let lookShotRadius: CGFloat = 9
    static let lookTileGap: CGFloat = 14

    // MARK: Steps and the one thing

    static let setupStepSize: CGFloat = 18
    static let setupStepGap: CGFloat = 14
    /// README-DS gives it 200 to 300 pt.
    static let oneThingPictureWidth: CGFloat = 240
    static let oneThingRowHeight: CGFloat = 36
    static let oneThingLabelWidth: CGFloat = 84
}
