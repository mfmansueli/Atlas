//
//  KeyFileName.swift
//  Atlas
//

import Foundation

/// App Store Connect names downloaded keys `AuthKey_<KEYID>.p8`, so the
/// Key ID can be filled in from the file name. An individual key may come
/// as `ApiKey_<KEYID>.p8`, which is read the same way. A browser's
/// duplicate suffix (`AuthKey_2X9R4HXF34 (1).p8`) is ignored.
enum KeyFileName {
    static let prefixes = ["AuthKey_", "ApiKey_"]

    static func keyID(from fileName: String) -> String? {
        let name = (fileName as NSString).deletingPathExtension
        guard let prefix = prefixes.first(where: name.hasPrefix) else { return nil }
        let keyID = String(name.dropFirst(prefix.count).prefix { $0.isASCII && ($0.isLetter || $0.isNumber) })
        return CredentialsValidator.keyIDIssue(keyID) == nil ? keyID : nil
    }
}
