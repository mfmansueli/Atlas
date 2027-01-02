//
//  PageTestPromotion.swift
//  Atlas
//

import Foundation
import Observation

/// Puts a version's screenshots and App Previews on the page (`POST
/// /v1/appStoreVersionPromotions`), and on the version being prepared when
/// it's asked too: one call each, the page first. When only the second one
/// fails, the page has changed for good, so that one alone can be tried
/// again.
@MainActor
@Observable
final class PageTestPromotion {
    enum Outcome: Hashable, Sendable {
        case used
        /// The page didn't change.
        case failed(AppleErrorCopy)
        /// The page changed; the version being prepared didn't.
        case missed(version: StorePageVersion, AppleErrorCopy)
    }

    private(set) var isSending = false
    private(set) var outcome: Outcome?

    let calls: PageTestCalls
    @ObservationIgnored private let requests: any PageTestRequesting

    init(requests: any PageTestRequesting, calls: PageTestCalls = PageTestCalls()) {
        self.requests = requests
        self.calls = calls
    }

    /// `title` is the version's, e.g. "Version B".
    func use(_ versionID: String, titled title: String, on live: StorePageVersion, andOn next: StorePageVersion?) async {
        guard !isSending else { return }
        isSending = true
        defer { isSending = false }
        outcome = nil
        do {
            try await promote(versionID, on: live)
        } catch {
            outcome = .failed(AppleErrorCopy(
                String(localized: "\(title) isn’t on your page.", comment: "kind:error · page test; the variable is “Version B”"), error: error
            ))
            return
        }
        await addToNext(versionID, titled: title, next: next)
    }

    /// Only the version being prepared, after the page changed.
    func tryAgain(_ versionID: String, titled title: String) async {
        guard !isSending, case let .missed(next, _)? = outcome else { return }
        isSending = true
        defer { isSending = false }
        await addToNext(versionID, titled: title, next: next)
    }

    private func addToNext(_ versionID: String, titled title: String, next: StorePageVersion?) async {
        guard let next else {
            outcome = .used
            return
        }
        do {
            try await promote(versionID, on: next)
            outcome = .used
        } catch {
            outcome = .missed(version: next, AppleErrorCopy(
                String(
                    localized: "\(title) is on your page. Version \(next.versionString) still has its old screenshots.",
                    comment: "kind:error · page test; the first variable is “Version B”, the second a version number"
                ),
                error: error
            ))
        }
    }

    private func promote(_ versionID: String, on version: StorePageVersion) async throws {
        let requests = requests
        try await calls { try await requests.promoteProductPageTreatment(id: versionID, storeVersionID: version.id) }
    }
}
