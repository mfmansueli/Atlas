//
//  PromotedPictureSource.swift
//  Atlas
//

import Foundation

/// Where a purchase's picture comes from: the file waiting in Review & Push
/// or App Store Connect's.
enum PromotedPictureSource: Hashable, Sendable {
    case file(URL)
    case remote(URL)
    case missing

    /// How many pixels are asked of Apple: enough for the sheet's 112 pt.
    static let pixels = 256

    init(waiting push: PromotedPicturePush?, picture: PurchasePicture?) {
        if let push {
            self = .file(URL(filePath: push.path))
        } else if let url = picture?.url(side: Self.pixels) {
            self = .remote(url)
        } else {
            self = .missing
        }
    }

    var url: URL? {
        switch self {
        case let .file(url), let .remote(url): url
        case .missing: nil
        }
    }
}
