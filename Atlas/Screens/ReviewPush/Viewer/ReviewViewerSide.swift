//
//  ReviewViewerSide.swift
//  Atlas
//

import Foundation

/// Which side of a slot's old → new the viewer shows: what's on App Store
/// Connect now, or what the push sends.
enum ReviewViewerSide: String, CaseIterable, Hashable, Sendable {
    case live
    case new

    /// "Current", "New".
    var title: String {
        switch self {
        case .live: String(localized: "Current", comment: "kind:tab · Review & Push's viewer, what App Store Connect has now")
        case .new: String(localized: "New")
        }
    }

    var other: ReviewViewerSide { self == .live ? .new : .live }
}
