//
//  RejectionStore.swift
//  Atlas
//

import Foundation
import Observation

/// The fixes suggested for each app's rejected version, kept on this Mac
/// until it's submitted again.
@MainActor
@Observable
final class RejectionStore: AppKeyedStore {
    static let shared = RejectionStore(defaults: sharedDefaults)

    private(set) var reports: [StoreApp.ID: RejectionReport]
    @ObservationIgnored private let defaults: UserDefaults?
    static let key = "rejection.reports"

    /// Tests and debug scenes keep theirs in memory.
    private static var sharedDefaults: UserDefaults? {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return nil }
        #endif
        return .standard
    }

    init(defaults: UserDefaults? = nil) {
        self.defaults = defaults
        let data = defaults?.data(forKey: Self.key)
        reports = data.flatMap { try? JSONDecoder().decode([StoreApp.ID: RejectionReport].self, from: $0) } ?? [:]
    }

    /// The fixes for `version`; an older version's don't count.
    func report(for appID: StoreApp.ID, version: String) -> RejectionReport? {
        guard let report = reports[appID], report.versionString == version else { return nil }
        return report
    }

    func set(_ report: RejectionReport) {
        reports[report.appID] = report
        save()
    }

    /// Submitted again: another rejection would have another reason.
    func remove(for appID: StoreApp.ID) {
        guard reports.removeValue(forKey: appID) != nil else { return }
        save()
    }

    private func save() {
        guard let defaults, let data = try? JSONEncoder().encode(reports) else { return }
        defaults.set(data, forKey: Self.key)
    }

    // MARK: - Start Over in the Sample App

    func takeOut(_ appID: StoreApp.ID) -> @MainActor () -> Void {
        let kept = reports[appID]
        remove(for: appID)
        return { if let kept { self.set(kept) } else { self.remove(for: appID) } }
    }
}
