//
//  EncryptionDocumentPanel.swift
//  Atlas
//

import AppKit

/// The open panel of Choose File… for an encryption declaration. Apple
/// names no kinds of files, so any is taken.
@MainActor
enum EncryptionDocumentPanel {
    static func choose() -> URL? {
        let panel = NSOpenPanel()
        panel.title = String(localized: "Choose the Encryption Document", comment: "kind:sheet-title · the open panel of Choose File…")
        panel.message = String(localized: "Only Apple sees it. A declaration takes one file.", comment: "kind:description · the open panel of Choose File…")
        panel.prompt = String(localized: "Choose", comment: "kind:button · the open panel of Choose File…")
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK else { return nil }
        return panel.url
    }
}
