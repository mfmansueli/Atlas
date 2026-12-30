//
//  PushStepPartsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The countries or languages of a step, from what it reports, and the
/// error that names the refused ones.
@MainActor
@Suite("PushStepParts")
struct PushStepPartsTests {
    @Test func theyFollowWhatTheStepReports() {
        var parts = PushStepParts(.countries)
        parts.apply(.listed(["USA", "BRA", "IND", "BRA"], done: ["USA"]))
        #expect(parts.parts.map(\.id) == ["USA", "BRA", "IND"], "Each once")
        #expect(parts.doneCount == 1)
        parts.apply(.changed(["BRA", "IND"], .sending))
        #expect(parts.parts.map(\.state) == [.done, .sending, .sending])
        parts.apply(.changed(["BRA"], .failed("409")))
        parts.apply(.changed(["IND"], .done))
        #expect(parts.doneCount == 2)
        #expect(parts.refusedCount == 1)
        #expect(abs(parts.fraction - 2.0 / 3.0) < 0.001)
    }

    @Test func whatNeverWentWasntSentOnceItStops() {
        var parts = PushStepParts(.countries)
        parts.apply(.listed(["USA", "BRA", "IND", "GBR"], done: ["USA"]))
        parts.apply(.changed(["BRA"], .sending))
        parts.apply(.changed(["IND"], .failed("409")))
        #expect(parts.stopped.parts.map(\.state) == [.done, .notSent, .failed("409"), .notSent])
        #expect(PushStepParts(.countries).fraction == 0)
    }

    @Test func namesAreCountriesAndLanguages() {
        #expect(PushStepParts(.countries).name(of: "BRA") == "Brazil")
        #expect(PushStepParts(.countries).name(of: "T001") == "T001", "Unknown ones keep their code")
        #expect(PushStepParts(.languages).name(of: "de-DE") == StoreLocaleCatalog.locale(code: "de-DE")?.name)
    }

    @Test func theErrorNamesUpToThreeAndCountsMore() {
        let two = PushStepPartsRefused(kind: .countries, ids: ["IND", "BRA"], reason: "Not allowed.")
        #expect(two.errorDescription == """
        Apple refused \(["Brazil", "India"].formatted(.list(type: .and))). The rest went in. Retry sends only what’s missing.
        Details: Not allowed.
        """)
        let many = PushStepPartsRefused(kind: .countries, ids: ["IND", "BRA", "USA", "GBR"], reason: "Not allowed")
        #expect(many.errorDescription?.hasPrefix("Apple refused 4 countries. The rest went in.") == true)
    }

    /// One that timed out may have gone through.
    @Test func onlyWhatNeverLeftIsNotSent() {
        #expect(PushProgressState(partError: AppStoreConnectError.rateLimited) == .notSent)
        #expect(PushProgressState(partError: URLError(.notConnectedToInternet)) == .notSent)
        #expect(PushProgressState(partError: URLError(.timedOut)).failureReason != nil)
        let refusal = IntroductoryOffersTransport.refusal
        #expect(PushProgressState(partError: refusal) == .failed(PushController.refusalText(refusal)))
    }

    @Test func onlyA4xxAboutTheRequestIsARefusal() {
        #expect(IntroductoryOffersTransport.refusal.isRefusal)
        #expect(AppStoreConnectError.server(statusCode: 422, detail: nil).isRefusal)
        #expect(!AppStoreConnectError.server(statusCode: 503, detail: nil).isRefusal)
        #expect(!AppStoreConnectError.rateLimited.isRefusal)
        #expect(!AppStoreConnectError.unauthorized.isRefusal)
    }
}
