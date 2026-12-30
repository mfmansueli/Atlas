//
//  ReviewerFileItem.swift
//  Atlas
//

import Foundation

/// One row of Files for the reviewer: a file App Store Connect has, one it
/// loses with the next push, or one that waits to be uploaded.
enum ReviewerFileItem: Identifiable, Hashable, Sendable {
    case onApple(ReviewerFile)
    /// Removed here: it goes with the next push.
    case leaving(ReviewerFile)
    case waiting(changeID: PendingChange.ID, push: ReviewerFilePush)

    var id: String {
        switch self {
        case let .onApple(file), let .leaving(file): file.id
        case let .waiting(changeID, _): changeID
        }
    }

    var fileName: String {
        switch self {
        case let .onApple(file), let .leaving(file): file.fileName
        case let .waiting(_, push): push.fileName
        }
    }

    private var sizeText: String? {
        switch self {
        case let .onApple(file), let .leaving(file): file.fileSize.map(ReviewerFile.sizeText)
        case let .waiting(_, push): ReviewerFile.sizeText(push.fileSize)
        }
    }

    /// Under the name: "24 MB · In App Store Connect".
    var detail: String {
        [sizeText, statusText].compactMap(\.self).joined(separator: " · ")
    }

    private var statusText: String {
        switch self {
        case let .onApple(file):
            switch file.state {
            case .ready: String(localized: "In App Store Connect", comment: "kind:status · a file for the reviewer")
            case .processing: String(localized: "Apple is processing it", comment: "kind:status · a file for the reviewer")
            case .failed: String(localized: "Apple couldn’t read it. Remove it and add it again.", comment: "kind:status · a file for the reviewer")
            }
        case .leaving:
            String(localized: "Removed when you push", comment: "kind:status · a file for the reviewer")
        case .waiting:
            String(localized: "Not pushed", comment: "kind:status · a file for the reviewer")
        }
    }

    /// Something of it waits in Review & Push.
    var isPending: Bool {
        if case .onApple = self { return false }
        return true
    }

    var isLeaving: Bool {
        if case .leaving = self { return true }
        return false
    }

    var hasFailed: Bool {
        if case let .onApple(file) = self { return file.state == .failed }
        return false
    }
}
