//
//  Metrics+CampaignLinks.swift
//  Atlas
//

import CoreGraphics

/// Campaign links' sizes (board 109, README-DS §23; design-tokens.json →
/// campaignLinks).
extension Metrics {
    /// The number of a step, in its accent-tint circle.
    static let linkStepNumber: CGFloat = 18
    /// The table's Downloads and Copy columns; Link and Opens share the
    /// rest, `linkNameShare` to `linkOpensShare`.
    static let linkDownloadsColumn: CGFloat = 116
    static let linkCopyColumn: CGFloat = 78
    static let linkNameShare: CGFloat = 1.7
    static let linkOpensShare: CGFloat = 1.3
    /// The New Link sheet.
    static let newLinkSheetWidth: CGFloat = 520
    /// The provider number's field in Settings → Accounts.
    static let providerNumberField: CGFloat = 120
}
