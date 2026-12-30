//
//  RetentionImageProblem.swift
//  Atlas
//

import Foundation

/// Why an image can't go on a retention message.
enum RetentionImageProblem: Hashable, Sendable {
    case notPNG
    case wrongSize(PixelSize)
    case transparency
    case unreadable

    var message: String {
        switch self {
        case .notPNG:
            String(localized: "It isn’t a PNG.")
        case let .wrongSize(size):
            String(localized: "It’s \(size.title). Apple takes 3840 × 2160 or 5244 × 2950.", comment: "kind:error · a retention message’s image")
        case .transparency:
            String(localized: "It has transparency, which Apple doesn’t take.")
        case .unreadable:
            String(localized: "Atlas couldn’t read it as an image.")
        }
    }
}
