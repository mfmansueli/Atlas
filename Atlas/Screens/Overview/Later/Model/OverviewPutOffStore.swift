//
//  OverviewPutOffStore.swift
//  Atlas
//

import Foundation
import Observation

/// Rows of "When you have time" the person put off with Not Now. They come
/// back after `length`, if they're still worth doing.
@MainActor
@Observable
final class OverviewPutOffStore: AppKeyedStore {
    static let shared = OverviewPutOffStore(defaults: sharedDefaults)
    /// Two weeks: long enough to stop asking, short enough not to lose it.
    nonisolated static let length: TimeInterval = 14 * 24 * 60 * 60
    static let key = "overview.putOff"

    private var dates: [String: Date]
    @ObservationIgnored private let defaults: UserDefaults?
    @ObservationIgnored var now: () -> Date = { .now }

    /// Tests and debug scenes keep theirs in memory.
    private static var sharedDefaults: UserDefaults? {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return nil }
        #endif
        return .standard
    }

    init(defaults: UserDefaults? = nil) {
        self.defaults = defaults
        dates = defaults?.dictionary(forKey: Self.key) as? [String: Date] ?? [:]
    }

    func isPutOff(_ id: OverviewRowContent.ID, appID: StoreApp.ID) -> Bool {
        dates[Self.name(id, appID)].map { now().timeIntervalSince($0) < Self.length } ?? false
    }

    func putOff(_ id: OverviewRowContent.ID, appID: StoreApp.ID) {
        let limit = now().addingTimeInterval(-Self.length)
        dates = dates.filter { $0.value > limit }
        dates[Self.name(id, appID)] = now()
        defaults?.set(dates, forKey: Self.key)
    }

    func bringBack(_ id: OverviewRowContent.ID, appID: StoreApp.ID) {
        dates[Self.name(id, appID)] = nil
        defaults?.set(dates, forKey: Self.key)
    }

    private static func name(_ id: OverviewRowContent.ID, _ appID: StoreApp.ID) -> String {
        "\(appID)/\(id)"
    }

    // MARK: - Start Over in the Sample App

    func takeOut(_ appID: StoreApp.ID) -> @MainActor () -> Void {
        let prefix = Self.name("", appID)
        let kept = dates.filter { $0.key.hasPrefix(prefix) }
        put([:], prefix: prefix)
        return { self.put(kept, prefix: prefix) }
    }

    private func put(_ list: [String: Date], prefix: String) {
        dates = dates.filter { !$0.key.hasPrefix(prefix) }.merging(list) { $1 }
        defaults?.set(dates, forKey: Self.key)
    }
}
