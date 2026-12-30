//
//  ScreenshotLibraryName.swift
//  Atlas
//

import Foundation

/// The name a screenshot gets in the App Asset Library, e.g.
/// "de-DE · Duo 1 · 9e107d9d372bb6826bd81d3542a419d6 · 7Q2K". The library
/// gives back no checksum of the file, as the old sets did, so its MD5 goes
/// in the name: that's how Atlas knows, on any Mac, that a screenshot is
/// the one it made and doesn't push it again. The code at the end keeps
/// each name different, which Apple asks for.
enum ScreenshotLibraryName {
    private static let separator = " · "
    private static let checksumLength = 32

    static func name(locale: String, slot: Int, checksum: String, suffix: String) -> String {
        [locale, "Duo \(slot + 1)", checksum, suffix].joined(separator: separator)
    }

    /// The file's MD5 in `name`; nil in a name Atlas didn't give.
    static func checksum(in name: String?) -> String? {
        name?.components(separatedBy: separator).first { part in
            part.count == checksumLength && part.allSatisfy { $0.isASCII && $0.isHexDigit }
        }
    }
}
