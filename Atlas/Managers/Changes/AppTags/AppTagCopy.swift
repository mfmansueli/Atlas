//
//  AppTagCopy.swift
//  Atlas
//

import Foundation

/// The words a tag's state has everywhere: its row, its switch in
/// VoiceOver, its suggestion and Review & Push.
enum AppTagCopy {
    static func state(isShown: Bool) -> String {
        isShown
            ? String(localized: "Shown", comment: "kind:status · App Tags, Apple may show this tag")
            : String(localized: "Hidden", comment: "kind:status · App Tags, this tag doesn't show")
    }

    /// The switch: "Meditation, shown on the App Store".
    static func accessibilityText(_ tag: AppTag, isLast: Bool) -> String {
        if isLast {
            return String(
                localized: "\(tag.name), shown. The last tag can’t be hidden",
                comment: "kind:accessibility-label · App Tags, the switch of the only tag still shown"
            )
        }
        return tag.isShown
            ? String(localized: "\(tag.name), shown on the App Store", comment: "kind:accessibility-label · App Tags, a tag's switch")
            : String(localized: "\(tag.name), hidden on the App Store", comment: "kind:accessibility-label · App Tags, a tag's switch")
    }
}
