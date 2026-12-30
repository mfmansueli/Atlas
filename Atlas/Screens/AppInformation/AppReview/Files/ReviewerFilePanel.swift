//
//  ReviewerFilePanel.swift
//  Atlas
//

import AppKit
import UniformTypeIdentifiers

/// The open panel of Add Files… for the reviewer.
@MainActor
enum ReviewerFilePanel {
    static func choose() -> [URL]? {
        let panel = NSOpenPanel()
        panel.title = String(localized: "Add Files for the Reviewer", comment: "kind:sheet-title · the open panel of Add Files…")
        panel.message = String(localized: "Only App Review sees them.", comment: "kind:description · the open panel of Add Files…")
        panel.prompt = String(localized: "Add", comment: "kind:button · the open panel of Add Files…")
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.allowedContentTypes = ReviewerFileType.contentTypes
        guard panel.runModal() == .OK else { return nil }
        return panel.urls
    }
}
