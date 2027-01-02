//
//  PageTestServices.swift
//  Atlas
//

import Foundation

/// What the page test's page works with. `LivePageTestServices` asks App
/// Store Connect; the Sample App, DEBUG scenes and unit tests answer with
/// made-up data.
@MainActor
protocol PageTestServices {
    var requests: any PageTestRequesting { get }
    /// Where the versions' files go: one that also uploads.
    var transport: any PushTransport { get }
    var drafts: PageTestDraftStore { get }
    /// Where the chosen files wait.
    var files: ProductPageFilesFolder { get }
    /// The day the page is read on.
    var today: Date { get }
    /// The app's page now, and its test if it has one.
    func snapshot(for app: StoreApp) async throws -> PageTestSnapshot
    /// The image of an icon of a build or of a version at Apple, at most
    /// `side` pixels square; nil when Apple sent none.
    func icon(named name: String, template: String?, side: Int) -> AppIcon?
}

extension PageTestServices {
    var today: Date { .now }
    func icon(named _: String, template: String?, side: Int) -> AppIcon? { BuildIcon.url(template, side: side).map(AppIcon.remote) }
}
