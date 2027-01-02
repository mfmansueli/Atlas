//
//  DeviceSpec+SetLine.swift
//  Atlas
//

import Foundation

// The words of a device's line: "Required" or "Optional", and what
// VoiceOver reads on the set's line (README-DS §30): "Mac set, 5 of 10
// screenshots, 2880 by 1800 pixels, required".
extension DeviceSpec {
    var requirementTitle: String {
        isRequired
            ? String(localized: "Required", comment: "kind:status · a device App Review needs screenshots for")
            : String(localized: "Optional", comment: "kind:status · a device whose screenshots are optional")
    }

    /// VoiceOver's set line. `count` is nil on All Languages, where the
    /// line has no one language to count.
    func setLineLabel(size: PixelSize, count: Int?) -> String {
        var parts = [String(localized: "\(name) set", comment: "kind:a11y · the set's line, e.g. Mac set")]
        if let count {
            parts.append(String(localized: "\(count) of \(Self.capacity) screenshots", comment: "kind:a11y · the set's line, e.g. 5 of 10 screenshots"))
        }
        parts.append(Self.spokenPixels(size))
        parts.append(isRequired
            ? String(localized: "required", comment: "kind:a11y · the set's line, the device needs screenshots")
            : String(localized: "optional", comment: "kind:a11y · the set's line, the device's screenshots are optional"))
        if sameSizeInEveryLanguage {
            parts.append(String(localized: "the same size in every language", comment: "kind:a11y · the set's line, Apple Watch"))
        }
        return parts.joined(separator: ", ")
    }

    /// "2880 by 1800 pixels", without grouping: VoiceOver reads "×" as
    /// "multiplication sign".
    static func spokenPixels(_ size: PixelSize) -> String {
        String(localized: "\(String(size.width)) by \(String(size.height)) pixels", comment: "kind:a11y · a size in pixels")
    }
}
