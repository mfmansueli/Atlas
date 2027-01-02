//
//  PageTestModel+Pictures.swift
//  Atlas
//

import CoreGraphics
import Foundation

extension PageTestModel {
    /// A screenshot, at most `maxPixel` high: from Apple, or from the file
    /// chosen on this Mac.
    func picture(of shot: PageTestShot, maxPixel: Int) async -> CGImage? {
        switch shot {
        case let .file(url):
            return await PageShotsThumbnailLoader.image(at: url, maxPixel: maxPixel)
        case let .live(screenshot):
            // The Sample App keeps what was sent on this Mac.
            if let url = screenshot.imageURLTemplate.flatMap(URL.init(string:)), url.isFileURL {
                return await PageShotsThumbnailLoader.image(at: url, maxPixel: maxPixel)
            }
            return await image(screenshot, maxPixel)
        }
    }
}
