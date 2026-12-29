//
//  WhatsNewVersionMention+Fix.swift
//  Atlas
//

import Foundation

extension WhatsNewVersionMention {
    /// `text` with every "1.2.1" as "1.2.2", and nothing else changed:
    /// "11.2.1" and "1.2.10" are other numbers.
    static func replacing(_ old: String, with new: String, in text: String) -> String {
        let pattern = "(?<![\\p{N}.,])" + NSRegularExpression.escapedPattern(for: old) + "(?![\\p{N}]|[.,]\\d)"
        return text.replacingOccurrences(of: pattern, with: NSRegularExpression.escapedTemplate(for: new), options: .regularExpression)
    }
}
