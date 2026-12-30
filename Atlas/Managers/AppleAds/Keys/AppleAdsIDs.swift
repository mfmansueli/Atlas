//
//  AppleAdsIDs.swift
//  Atlas
//

import Foundation

/// The three IDs Apple Ads shows after the public key is saved. They name
/// the key; without its private half they open nothing.
struct AppleAdsIDs: Hashable, Codable, Sendable {
    var clientID = ""
    var teamID = ""
    var keyID = ""

    /// Without the spaces and line ends a paste brings along.
    var trimmed: AppleAdsIDs {
        AppleAdsIDs(clientID: Self.trim(clientID), teamID: Self.trim(teamID), keyID: Self.trim(keyID))
    }

    var isComplete: Bool {
        let ids = trimmed
        return !ids.clientID.isEmpty && !ids.teamID.isEmpty && !ids.keyID.isEmpty
    }

    /// Apple Ads shows the three as one block (“clientId SEARCHADS.… teamId
    /// SEARCHADS.… keyId …”). Pasted whole in any field, it fills them all;
    /// nil for anything else.
    init?(block: String) {
        let parts = block.split { $0.isWhitespace || $0 == ":" || $0 == "," || $0 == "=" || $0 == "\"" }.map(String.init)
        func value(after name: String) -> String? {
            guard let index = parts.firstIndex(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) else { return nil }
            return parts.indices.contains(index + 1) ? parts[index + 1] : nil
        }
        guard let client = value(after: "clientId"), let team = value(after: "teamId"), let key = value(after: "keyId") else { return nil }
        self.init(clientID: client, teamID: team, keyID: key)
    }

    init(clientID: String = "", teamID: String = "", keyID: String = "") {
        self.clientID = clientID
        self.teamID = teamID
        self.keyID = keyID
    }

    private static func trim(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
