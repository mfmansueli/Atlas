//
//  StudioSetChoice.swift
//  Atlas
//

import Foundation

/// The header's Current · New: the set App Store Connect has, or the one
/// waiting in Review & Push.
enum StudioSetChoice: String, CaseIterable, Hashable, Sendable, Identifiable {
    case live
    case new

    var id: String { rawValue }

    var title: String {
        switch self {
        case .live: String(localized: "Current", comment: "kind:tab · Screenshots, the set App Store Connect has now")
        case .new: String(localized: "New")
        }
    }
}
