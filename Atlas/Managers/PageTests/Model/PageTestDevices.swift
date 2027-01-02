//
//  PageTestDevices.swift
//  Atlas
//

import Foundation

/// The devices a page test reaches: Apple shows its versions on iPhone and
/// iPad only.
enum PageTestDevices {
    static let all: [ScreenshotDisplayType] = [.iPhone, .iPad]
}
