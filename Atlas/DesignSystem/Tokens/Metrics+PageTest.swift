//
//  Metrics+PageTest.swift
//  Atlas
//

import CoreGraphics

/// README-DS §38 (board 122): the page test's version cards and sheets, the
/// same as `design-tokens.json → pageTest`.
extension Metrics {
    /// Cards go side by side while each has this much.
    static let pageTestCardMinWidth: CGFloat = 168
    static let pageTestCardGap: CGFloat = 14
    static let pageTestCardRadius: CGFloat = 14
    static let pageTestCardPadding: CGFloat = 12
    /// Between a card's name, pictures, words and buttons.
    static let pageTestCardSpacing: CGFloat = 9
    /// The red edge of a version that can't start.
    static let pageTestProblemEdge: CGFloat = 1.5
    /// The version's icon, beside its screenshots.
    static let pageTestIconSide: CGFloat = 40
    static let pageTestShotHeight: CGFloat = 84
    /// On a page narrower than `pageTestCompactWidth`.
    static let pageTestShotCompactHeight: CGFloat = 60
    static let pageTestCompactWidth: CGFloat = 760
    /// Less room than this for a row's words puts its button under them.
    static let pageTestTextMinWidth: CGFloat = 220
    /// Use Version B….
    static let pageTestUseSheetWidth: CGFloat = 560
    /// Its groups and a version’s, which scroll in an 860 × 560 window.
    static let pageTestSheetListHeight: CGFloat = 340
    /// Edit…, Change… and Submit the Test….
    static let pageTestSheetWidth: CGFloat = 480
    static let pageTestConfirmSheetWidth: CGFloat = 420
    /// The chosen files in the version sheet.
    static let pageTestStripHeight: CGFloat = 96
    /// The column of a sheet row's symbol.
    static let pageTestSymbolColumn: CGFloat = 20
}
