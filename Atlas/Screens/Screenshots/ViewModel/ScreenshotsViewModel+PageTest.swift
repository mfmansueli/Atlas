//
//  ScreenshotsViewModel+PageTest.swift
//  Atlas
//

import Foundation

// The app's page test (board 122): Apple shows its versions on iPhone and
// iPad only, so an app that isn't there has none.
extension ScreenshotsViewModel {
    /// Where its page test is read; nil when these services have none.
    private var pageTestServices: (any PageTestServices)? { (services as? any PageTestProviding)?.pageTests }

    var offersPageTest: Bool { context.family.hasIPhoneAndIPad && services is any PageTestProviding }

    /// Opens the page test, as it was left.
    func openPageTest() {
        guard offersPageTest else { return }
        if pageTest == nil, let pageTests = pageTestServices {
            let services = services
            pageTest = PageTestModel(app: app, services: pageTests) { await services.liveImage($0, pixelWidth: $1) }
        }
        showsPageTest = pageTest != nil
    }

    /// "Page test · running, day 12"; nil while another page shows.
    var pageTestStatus: String? { showsPageTest ? pageTest?.status : nil }

    /// An assistant's page test suggestion, for the button that opens it.
    var pageTestSuggestionCount: Int { PageTestSuggestionStore.shared.suggestion(for: app.id) == nil ? 0 : 1 }
}
