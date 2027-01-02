//
//  SampleFacts.swift
//  Atlas
//

import Foundation

/// What more than one of Lumen Journal's pages says, once. The sections'
/// fixtures read it here, so no page of the Sample App says something else:
/// its versions and how 1.4 goes out, the build it goes with, the
/// subscription's names, the support address and the page's languages.
enum SampleFacts {
    // MARK: - Versions

    static let previousVersion = "1.2"
    /// On the App Store.
    static let liveVersion = "1.3"
    /// Being prepared.
    static let nextVersion = "1.4"
    /// An approved 1.4 waits for Release Now, which is a step of the sample.
    static let release = ReleaseOption.manual
    /// The build 1.4 goes with, and the one 1.3 came from.
    static let buildNumber = "212"
    static let liveBuildNumber = "205"

    static func buildID(_ number: String) -> String { "build-\(number)" }

    // MARK: - Subscription

    static let subscription = "Lumen Plus"
    static let monthly = "\(subscription) Monthly"
    static let annual = "\(subscription) Annual"

    // MARK: - Page

    /// What replies to reviews give as the address to write to.
    static let supportEmail = "help@lumen.example"

    /// A page of Lumen's own website. The boards' links are on lumen.app; the
    /// Sample App's on the Store Page's domain, which no one can register.
    static func website(_ path: String) -> String {
        (SampleStage.isOpen ? "https://lumen.example/" : "https://lumen.app/") + path
    }

    /// The Store Page's languages.
    static var languages: [String] { StorePageSampleData.presentLocales.map(\.code) }

    /// `codes` as the boards draw them; the page's own languages while the
    /// Sample App is open, in the boards' order.
    static func languages(boards codes: [String]) -> [String] {
        guard SampleStage.isOpen else { return codes }
        let page = languages
        return codes.filter(page.contains) + page.filter { !codes.contains($0) }
    }

    // MARK: - Dates

    /// The year of the sample's today; 2026 on the boards.
    static var year: Int {
        Calendar.gmtGregorian.component(.year, from: SampleStage.today ?? SampleStage.boardDay)
    }
}
