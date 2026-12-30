//
//  ReviewerFileProblem.swift
//  Atlas
//

import Foundation

/// Why a chosen file can't go to the reviewer, and what to do.
enum ReviewerFileProblem: LocalizedError, Equatable {
    case otherType(fileName: String)
    /// A folder, or a document that's one (some Pages files are).
    case folder(fileName: String)
    case empty(fileName: String)
    case unreadable(fileName: String)
    /// The version has the same file, or it waits already.
    case alreadyThere(fileName: String)

    var errorDescription: String? {
        switch self {
        case let .otherType(fileName):
            String(
                localized: "App Store Connect doesn’t take files like “\(fileName)”. Put it in a .zip and add that.",
                comment: "kind:error · App Review, a file for the reviewer"
            )
        case let .folder(fileName):
            String(localized: "“\(fileName)” is a folder. Put it in a .zip and add that.", comment: "kind:error · App Review, a file for the reviewer")
        case let .empty(fileName):
            String(localized: "“\(fileName)” is empty.", comment: "kind:error · App Review, a file for the reviewer")
        case let .unreadable(fileName):
            String(localized: "Atlas couldn’t read “\(fileName)”. Choose it again.", comment: "kind:error · App Review, a file for the reviewer")
        case let .alreadyThere(fileName):
            String(localized: "“\(fileName)” is here already.", comment: "kind:error · App Review, a file for the reviewer")
        }
    }
}
