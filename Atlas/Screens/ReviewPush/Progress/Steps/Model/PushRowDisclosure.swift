//
//  PushRowDisclosure.swift
//  Atlas
//

import Foundation

/// The chevron of a push row or step: whether it's open, what it opens for
/// VoiceOver, and the click.
struct PushRowDisclosure {
    var isOpen: Bool
    var title: String
    var identifier: String
    var toggle: () -> Void
}
