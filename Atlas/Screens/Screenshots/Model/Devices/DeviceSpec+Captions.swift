//
//  DeviceSpec+Captions.swift
//  Atlas
//

import Foundation

extension DeviceSpec.Device {
    /// The devices whose screenshots the caption template draws: iPhone,
    /// iPad and Mac. Watch, Vision Pro and iPhone Duo show no suggested
    /// captions (board 94).
    var usesCaptionTemplate: Bool {
        switch self {
        case .iPhone, .iPad, .mac: true
        case .iPhoneDuoOuter, .iPhoneDuoInner, .visionPro, .watch, .appleTV: false
        }
    }
}
