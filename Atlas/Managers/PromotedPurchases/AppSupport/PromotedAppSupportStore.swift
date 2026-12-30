//
//  PromotedAppSupportStore.swift
//  Atlas
//

import Foundation
import Observation

/// Keeps what each app can do with promoted purchases (`PromotedAppSupport`)
/// between launches, so the person is asked once.
@MainActor
@Observable
final class PromotedAppSupportStore: AppKeyedStore {
    static let shared: PromotedAppSupportStore = {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return PromotedAppSupportStore(defaults: nil) }
        #endif
        return PromotedAppSupportStore(defaults: .standard)
    }()

    static let key = "promotedPurchases.appSupport"
    /// A project looked through this recently isn't read again, unless the
    /// code was missing.
    static let freshness: TimeInterval = 3600

    private(set) var supports: [StoreApp.ID: PromotedAppSupport]
    @ObservationIgnored private let defaults: UserDefaults?

    init(defaults: UserDefaults?, supports: [StoreApp.ID: PromotedAppSupport] = [:]) {
        self.defaults = defaults
        let saved = defaults?.data(forKey: Self.key).flatMap { try? JSONDecoder().decode([StoreApp.ID: PromotedAppSupport].self, from: $0) } ?? [:]
        self.supports = saved.merging(supports) { _, new in new }
    }

    func state(for appID: StoreApp.ID, liveVersion: String?) -> PromotedAppSupportState {
        supports[appID]?.state(liveVersion: liveVersion) ?? .unknown
    }

    /// Whether the project is worth reading again now.
    func needsScan(_ appID: StoreApp.ID, now: Date = .now) -> Bool {
        guard let scan = supports[appID]?.scan else { return true }
        return scan.evidence == nil || now.timeIntervalSince(scan.readAt) > Self.freshness
    }

    func note(_ scan: PromotedAppSupport.Scan, for appID: StoreApp.ID, liveVersion: String?) {
        update(appID) { $0.note(scan, liveVersion: liveVersion) }
    }

    func note(_ answer: PromotedAppSupport.Answer, for appID: StoreApp.ID, liveVersion: String?) {
        update(appID) { $0.note(answer, liveVersion: liveVersion) }
    }

    private func update(_ appID: StoreApp.ID, _ change: (inout PromotedAppSupport) -> Void) {
        var support = supports[appID] ?? PromotedAppSupport()
        change(&support)
        guard supports[appID] != support else { return }
        supports[appID] = support
        if let data = try? JSONEncoder().encode(supports) { defaults?.set(data, forKey: Self.key) }
    }

    // MARK: - Start Over in the Sample App

    func takeOut(_ appID: StoreApp.ID) -> @MainActor () -> Void {
        let kept = supports[appID] ?? PromotedAppSupport()
        update(appID) { $0 = PromotedAppSupport() }
        return { self.update(appID) { $0 = kept } }
    }
}
