//
//  PushStepPartsEvent.swift
//  Atlas
//

import Foundation

/// What a step reports while it sends the same thing to many countries or
/// languages.
enum PushStepPartsEvent: Hashable, Sendable {
    /// Everything the step covers, and what App Store Connect already has.
    case listed([String], done: Set<String>)
    /// Where some of them stand now.
    case changed([String], PushProgressState)
}
