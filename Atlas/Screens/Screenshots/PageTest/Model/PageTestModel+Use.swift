//
//  PageTestModel+Use.swift
//  Atlas
//

import Foundation

// What Use Version B… says before it changes the page.
extension PageTestModel {
    /// "Everyone sees its screenshots from now on. You can’t undo this."
    static func useText(_ version: PageTestVersionAtApple) -> String {
        switch (version.screenshotCount > 0, version.previewCount > 0) {
        case (true, _):
            String(localized: "Everyone sees its screenshots from now on. You can’t undo this.", comment: "kind:sheet-body · page test")
        case (false, true):
            String(localized: "Everyone sees its App Previews from now on. You can’t undo this.", comment: "kind:sheet-body · page test")
        case (false, false) where version.news.artwork:
            String(localized: "Everyone sees its image from now on. You can’t undo this.", comment: "kind:sheet-body · page test, a header or search image")
        case (false, false):
            String(localized: "The test ends, and your page keeps its screenshots. You can’t undo this.", comment: "kind:sheet-body · page test")
        }
    }

    /// "5 screenshots and 1 App Preview"; nil when it has none of its own.
    static func mediaText(_ version: PageTestVersionAtApple) -> String? {
        let screenshots = version.screenshotCount == 1
            ? String(localized: "1 screenshot", comment: "kind:label · page test, a count")
            : String(localized: "\(version.screenshotCount) screenshots", comment: "kind:label · page test, a count")
        let previews = version.previewCount == 1
            ? String(localized: "1 App Preview", comment: "kind:label · page test, a count")
            : String(localized: "\(version.previewCount) App Previews", comment: "kind:label · page test, a count")
        return switch (version.screenshotCount > 0, version.previewCount > 0) {
        case (true, true):
            String(localized: "\(screenshots) and \(previews)", comment: "kind:label · page test; “5 screenshots and 1 App Preview”")
        case (true, false): screenshots
        case (false, true): previews
        case (false, false): version.news.artwork ? String(localized: "Its header or search image", comment: "kind:label · page test") : nil
        }
    }

    /// "They replace the ones on your page, in all 12 languages".
    func replacesText(_ version: PageTestVersionAtApple) -> String {
        let count = version.languages.count
        let place = count == languages.count || count == 0
            ? Self.languagesText(languages.count)
            : count == 1
            ? String(localized: "in 1 language", comment: "kind:label · page test, inside a sentence")
            : String(localized: "in \(count) languages", comment: "kind:label · page test, inside a sentence")
        return String(
            localized: "They replace the ones on your page, \(place)", comment: "kind:description · page test; the variable is “in all 12 languages”"
        )
    }

    /// "In preparation. Otherwise it goes out with the old screenshots."
    static var nextVersionText: String {
        String(
            localized: "In preparation. Otherwise it goes out with the old screenshots.", comment: "kind:description · page test, the version being prepared"
        )
    }
}
