//
//  MCPReviewerFiles.swift
//  Atlas
//

import Foundation

/// The person's files for the reviewer in tool answers: never. A demo
/// video's or a contract's name says enough to be private, so a change that
/// adds or removes one shows only that it's there. No tool reads, adds or
/// removes them. An encryption document the person chose is left out the
/// same way; an assistant can send its own.
enum MCPReviewerFiles {
    static let hiddenNote = "Left out: a file the person keeps for App Review. Assistants don't read these."

    /// `json` of `change` without the file's name and size.
    static func hiding(_ json: [String: JSONValue], of change: PendingChange) -> [String: JSONValue] {
        guard AppInformationChangeBuilder.isReviewerFile(change) || isPersonsEncryptionDocument(change) else { return json }
        var json = json
        for key in ["from", "to", "reason"] {
            json[key] = nil
        }
        json["hidden"] = .string(hiddenNote)
        return json
    }

    /// Only the document's own change names it: a new declaration's says
    /// "New declaration".
    private static func isPersonsEncryptionDocument(_ change: PendingChange) -> Bool {
        !change.source.isAssistant && change.requests.first?.path == EncryptionDocumentPush.collectionPath
    }
}
