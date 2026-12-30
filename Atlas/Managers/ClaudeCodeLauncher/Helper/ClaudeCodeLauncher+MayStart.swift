//
//  ClaudeCodeLauncher+MayStart.swift
//  Atlas
//

extension ClaudeCodeLauncher {
    /// Whether asking is worth a try. Asked right as Atlas opens, the
    /// helper isn't checked yet: `start` checks it first.
    var mayStart: Bool { canStart || helper == .unknown || helper == .checking }
}
