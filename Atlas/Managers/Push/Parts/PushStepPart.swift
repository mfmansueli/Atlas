//
//  PushStepPart.swift
//  Atlas
//

import Foundation

/// One country or language of a step that sends the same thing to many.
struct PushStepPart: Identifiable, Hashable, Sendable {
    /// App Store Connect's territory (`BRA`) or a locale (`pt-BR`).
    var id: String
    var state: PushProgressState = .waiting
}
