//
//  MCPReviewerFiles.swift
//  Atlas
//

import Foundation

/// The person's files for the reviewer in tool answers: never. A demo
/// video's or a contract's name says enough to be private, so a change that
/// adds or removes one shows only that it's there. No tool reads, adds or
/// removes them.
enum MCPReviewerFiles {
    static let hiddenNote = "Left out: a file the person keeps for App Review. Assistants don't read these."

    /// `json` of `change` without the file's name and size.
    static func hiding(_ json: [String: JSONValue], of change: PendingChange) -> [String: JSONValue] {
        guard AppInformationChangeBuilder.isReviewerFile(change) else { return json }
        var json = json
        for key in ["from", "to", "reason"] {
            json[key] = nil
        }
        json["hidden"] = .string(hiddenNote)
        return json
    }
}
