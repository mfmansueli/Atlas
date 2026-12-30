//
//  ScreenshotsPlace.swift
//  Atlas
//

import Foundation

/// Where the screenshots App Store Connect has are: what people see, in the
/// next version, which nobody sees yet, or with Apple. It's the word for
/// every screenshot, App Preview and language with nothing left to push.
enum ScreenshotsPlace: Hashable, Sendable {
    case onAppStore
    /// In the version being written, e.g. `1.4`.
    case inVersion(String)
    /// Sent to Apple with the version, which isn't out yet.
    case sent

    var title: String {
        switch self {
        case .onAppStore:
            String(localized: "On the App Store", comment: "kind:status · a screenshot, App Preview or language as people see it now")
        case let .inVersion(number):
            String(localized: "In \(number)", comment: "kind:status · a screenshot App Store Connect has in the next version, not out yet")
        case .sent where SampleStage.isOpen: SampleText.submittedShort
        case .sent:
            String(localized: "Sent", comment: "kind:badge · a screenshot that went to Apple with the version")
        }
    }
}
