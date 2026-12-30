//
//  MCPServerController+ClientTitle.swift
//  Atlas
//

import Foundation

/// What the buttons that ask an assistant call it.
extension MCPServerController {
    /// The connected assistant's name, or Claude Code before one connects.
    /// Whichever it is, the Sample App calls it "your assistant".
    var clientTitle: String {
        guard !SampleStage.isOpen, let session = sessions.first else { return Self.defaultClientTitle }
        return session.displayName
    }

    nonisolated static var defaultClientTitle: String {
        SampleStage.isOpen ? SampleText.yourAssistant : MCPClientKind.claudeCode.title
    }
}
