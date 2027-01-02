//
//  WorkspaceAutopilotAction+Version.swift
//  Atlas
//

import Foundation

extension WorkspaceAutopilotAction {
    /// It writes into the next version: its texts or its screenshots.
    /// Header and search artwork isn't: App Review looks at it on its own.
    var changesNextVersion: Bool {
        switch self {
        case .suggestTexts, .suggestSourceLanguageOnly, .translateNewLanguage, .writeWhatsNew, .makeScreenshots, .makeAppPreview, .recaptureSome: true
        default: false
        }
    }

    /// Whether an app whose device has `pieces` can have what it makes: the
    /// App Preview where Autopilot can record one, and the header and search
    /// artwork where the App Store shows them (README-DS §30).
    func isOffered(with pieces: DeviceSpec.Pieces) -> Bool {
        switch self {
        case .makeAppPreview: pieces.recordsAppPreview
        case .makeArtwork: pieces.hasHeaderAndSearch
        default: true
        }
    }

    /// The section's actions now: while Apple has the next version
    /// (`isVersionLocked`), the ones that change it leave the bar, and so do
    /// the ones the app's own device can't have.
    static func actions(
        for section: AppWorkspaceSection, detail: WorkspaceAutopilotDetail?, isVersionLocked: Bool,
        pieces: DeviceSpec.Pieces = DeviceSpec.iPhone.pieces
    ) -> [Self] {
        actions(for: section, detail: detail).filter { action in
            (!isVersionLocked || !action.changesNextVersion) && action.isOffered(with: pieces)
        }
    }
}
