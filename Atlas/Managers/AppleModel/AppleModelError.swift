//
//  AppleModelError.swift
//  Atlas
//

import Foundation

/// Why Apple's model wrote nothing for one text.
enum AppleModelError: Error, Equatable, Sendable {
    /// It isn't ready (again): the text waits.
    case notReady
    /// It doesn't write in the text's language.
    case language
    /// It wouldn't write about this, or its answer broke a rule.
    case refused
    /// It's busy, or the text was too long; tried again later.
    case failed
}
