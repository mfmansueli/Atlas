//
//  PageTestNews.swift
//  Atlas
//

import Foundation

/// What a version of the page shows that the page now doesn't.
struct PageTestNews: Hashable, Sendable {
    var icon = false
    var screenshots = false
    var appPreviews = false
    /// The header or the search image, which a test made in Review & Push
    /// changes.
    var artwork = false

    var isEmpty: Bool { !icon && !screenshots && !appPreviews && !artwork }

    /// "New screenshots and icon"; nil when nothing is new.
    var caption: String? {
        switch (screenshots, appPreviews, icon) {
        case (true, false, false): String(localized: "New screenshots", comment: "kind:label · page test, what a version changes")
        case (false, false, true): String(localized: "New icon", comment: "kind:label · page test, what a version changes")
        case (true, false, true): String(localized: "New screenshots and icon", comment: "kind:label · page test, what a version changes")
        case (false, true, false): String(localized: "New App Previews", comment: "kind:label · page test, what a version changes")
        case (true, true, false): String(localized: "New screenshots and App Previews", comment: "kind:label · page test, what a version changes")
        case (false, true, true): String(localized: "New App Previews and icon", comment: "kind:label · page test, what a version changes")
        case (true, true, true): String(localized: "New screenshots, App Previews and icon", comment: "kind:label · page test, what a version changes")
        case (false, false, false):
            artwork ? String(localized: "New header or search image", comment: "kind:label · page test, what a version changes") : nil
        }
    }
}
