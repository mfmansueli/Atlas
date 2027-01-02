//
//  PageTestDraft.swift
//  Atlas
//

import Foundation

/// A page test being prepared on this Mac. Nothing is at Apple until the
/// person submits it.
struct PageTestDraft: Codable, Hashable, Sendable {
    /// Apple's limit beside the page as it is.
    static let maximumVersions = 3
    static let defaultTraffic = 50

    /// Seen only in App Store Connect and Atlas; empty until it's named.
    var name = ""
    /// How many of the page's visitors see a version, in percent.
    var trafficProportion = PageTestDraft.defaultTraffic
    var versions: [PageTestVersionDraft] = []
    /// When Save for Later kept it.
    var savedAt: Date?

    var isEmpty: Bool { versions.isEmpty && name.isEmpty && trafficProportion == Self.defaultTraffic }
    var takesAnother: Bool { versions.count < Self.maximumVersions }

    /// Every file on this Mac the test needs.
    var filePaths: Set<String> { versions.reduce(into: []) { $0.formUnion($1.filePaths) } }

    /// "Version B" for the second one.
    static func title(at index: Int) -> String {
        let letter = String(UnicodeScalar(UInt8(ascii: "A") + UInt8(min(max(index, 0), 25))))
        return String(localized: "Version \(letter)", comment: "kind:title · page test, a version of the page by its letter")
    }

    func title(of version: PageTestVersionDraft) -> String {
        Self.title(at: versions.firstIndex { $0.id == version.id } ?? 0)
    }
}
