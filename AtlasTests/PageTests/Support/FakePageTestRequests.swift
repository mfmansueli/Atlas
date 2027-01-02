//
//  FakePageTestRequests.swift
//  AtlasTests
//

import Foundation
import Synchronization
@testable import Atlas

/// App Store Connect's side of a page test, in memory: every call is logged
/// in order (`create Warm colors 50`, `version Version A AppIcon-Warm`,
/// `language tr-1 de-DE`, `promote tr-2 live`), and the scripted ones fail
/// until `heal`.
final class FakePageTestRequests: PageTestRequesting {
    private struct State {
        var log: [String] = []
        var tests: [ProductPageExperiment]
        var failures: [String: AppStoreConnectError]
        var nextVersion = 1
        var onCall: (@MainActor @Sendable (String) -> Void)?
    }

    /// What App Store Connect says of a new test.
    private let reviewRequired: Bool?
    private let state: Mutex<State>

    /// `failures` by the start of the logged call.
    init(tests: [ProductPageExperiment] = [], reviewRequired: Bool? = true, failures: [String: AppStoreConnectError] = [:]) {
        self.reviewRequired = reviewRequired
        state = Mutex(State(tests: tests, failures: failures))
    }

    var log: [String] { state.withLock { $0.log } }
    var tests: [ProductPageExperiment] { state.withLock { $0.tests } }

    /// Every call goes through from now on.
    func heal() { state.withLock { $0.failures = [:] } }

    /// Runs after each call is logged.
    func onCall(_ body: @escaping @MainActor @Sendable (String) -> Void) { state.withLock { $0.onCall = body } }

    private func call(_ line: String) async throws {
        let (failure, onCall) = state.withLock { state in
            state.log.append(line)
            return (state.failures.first { line.hasPrefix($0.key) }?.value, state.onCall)
        }
        if let onCall { await onCall(line) }
        if let failure { throw failure }
    }

    private func setState(_ value: String, of id: String) {
        state.withLock { state in
            guard let index = state.tests.firstIndex(where: { $0.id == id }) else { return }
            state.tests[index].state = value
        }
    }

    func productPageExperiments(appID _: StoreApp.ID) async throws -> [ProductPageExperiment] {
        try await call("tests")
        return tests
    }

    func createProductPageExperiment(appID _: StoreApp.ID, name: String, trafficProportion: Int) async throws -> ProductPageExperiment {
        try await call("create \(name) \(trafficProportion)")
        let test = ProductPageExperiment(
            id: "exp-new", name: name, platform: "IOS", state: "PREPARE_FOR_SUBMISSION", trafficProportion: trafficProportion, reviewRequired: reviewRequired
        )
        state.withLock { $0.tests.append(test) }
        return test
    }

    func createProductPageTreatment(experimentID _: String, name: String, iconName: String?) async throws -> ProductPageTreatment {
        try await call("version \(name) \(iconName ?? "-")")
        let id = state.withLock { state in
            defer { state.nextVersion += 1 }
            return "tr-\(state.nextVersion)"
        }
        return ProductPageTreatment(id: id, name: name, iconName: iconName)
    }

    func createProductPageTreatmentLocalization(treatmentID: String, locale: String) async throws -> ProductPageTreatmentLocalization {
        try await call("language \(treatmentID) \(locale)")
        return ProductPageTreatmentLocalization(id: "\(treatmentID)-\(locale)", locale: locale)
    }

    func startProductPageExperiment(id: String) async throws {
        try await call("start \(id)")
        setState("APPROVED", of: id)
    }

    func stopProductPageExperiment(id: String) async throws {
        try await call("stop \(id)")
        setState("STOPPED", of: id)
    }

    func deleteProductPageExperiment(id: String) async throws {
        try await call("delete \(id)")
        state.withLock { state in state.tests.removeAll { $0.id == id } }
    }

    func promoteProductPageTreatment(id: String, storeVersionID: String) async throws {
        try await call("promote \(id) \(storeVersionID)")
    }
}
