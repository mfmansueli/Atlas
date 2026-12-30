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

    /// The section's actions now: while Apple has the next version
    /// (`isVersionLocked`), the ones that change it leave the bar.
    static func actions(for section: AppWorkspaceSection, detail: WorkspaceAutopilotDetail?, isVersionLocked: Bool) -> [Self] {
        actions(for: section, detail: detail).filter { !isVersionLocked || !$0.changesNextVersion }
    }
}
