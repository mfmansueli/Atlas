//
//  ScreenshotsDocument+Shots.swift
//  Atlas
//

import Foundation

extension ScreenshotsDocument {
    /// What the screenshots are made from differs: the template, captions,
    /// captures, languages or sets changed by hand. A suggestion dismissed,
    /// or artwork, isn't.
    func shotsDiffer(from other: ScreenshotsDocument) -> Bool {
        history != other.history || captions != other.captions || captures != other.captures || scope != other.scope
            || deviceScreens != other.deviceScreens || handSets != other.handSets
    }
}
