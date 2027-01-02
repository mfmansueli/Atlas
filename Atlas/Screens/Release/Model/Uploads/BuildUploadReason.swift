//
//  BuildUploadReason.swift
//  Atlas
//

import Foundation

/// What Apple says about an upload: its code and its text, as Apple wrote
/// them. Only ever shown under Details.
struct BuildUploadReason: Hashable, Sendable {
    var code: String?
    var description: String?

    /// "90683 · Missing purpose string in Info.plist.", or the part there
    /// is; nil when Apple left both empty.
    var text: String? {
        let parts = [code, description].compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}
