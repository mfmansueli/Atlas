//
//  PageTestSnapshot.swift
//  Atlas
//

import Foundation

/// What the page test's page needs of App Store Connect: the iOS page now,
/// the version being prepared, the icons its build has, and the test.
struct PageTestSnapshot: Hashable, Sendable {
    /// The version on the App Store; nil before the first one is out.
    var liveVersion: StorePageVersion?
    /// The version being prepared or with Apple.
    var nextVersion: StorePageVersion?
    /// The number of the build on the App Store, e.g. "204".
    var buildNumber: String?
    /// The icons of that build a test can show.
    var icons: [BuildIcon] = []
    /// The page's languages, the app's first one first.
    var languages: [String] = []
    /// The page's sets in the first language.
    var pageSets: [LiveScreenshotSet] = []
    /// The test in the way of a new one, or the last one a version was used
    /// from.
    var test: PageTestAtApple?

    var primaryLocale: String { languages.first ?? "en-US" }

    /// The page's screenshots the card draws: iPhone's, else iPad's.
    var pageShots: [LiveScreenshot] {
        PageTestDevices.all.lazy.compactMap { device in
            pageSets.first { $0.displayType == device && !$0.screenshots.isEmpty }?.screenshots
        }.first ?? []
    }

    /// The version a chosen version's screenshots can also go out with: one
    /// being prepared that still takes edits.
    var preparedVersion: StorePageVersion? {
        nextVersion.flatMap { $0.isEditable && !$0.isQueued ? $0 : nil }
    }

    func hasIcon(named name: String) -> Bool { icons.contains { $0.name == name } }
}
