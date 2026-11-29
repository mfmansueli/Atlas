//
//  FoundFileState.swift
//  Atlas
//

import Foundation

/// Where a `FoundFileCard` stands (README-DS §18.8, board 102).
enum FoundFileState: CaseIterable, Hashable, Sendable {
    /// Atlas found the file and offers it: Use It.
    case found
    /// The file is in use: the card turns okSurface.
    case used
    /// The file is being checked (grey, never AI): a spinner, still under
    /// Reduce Motion.
    case checking
    /// The check failed; the banner under the card says why.
    case failed
    /// Nothing was found where Atlas looked.
    case missing

    /// The tile's symbol: the key, a check once used, a folder when nothing
    /// was found.
    var systemImage: String {
        switch self {
        case .found, .checking, .failed: "key"
        case .used: "checkmark.circle"
        case .missing: "folder"
        }
    }

    var isDone: Bool { self == .used }
}
