//
//  ReleaseStore+LiveDates.swift
//  Atlas
//

import Foundation

// When each version went live, for Results (board 98): a pushed change is
// read from the day its version went live, not the day it was pushed.
extension ReleaseStore {
    /// The phases a version is on the App Store in: rolling out counts.
    static let livePhaseKeys: Set<String> = [ReleasePhase.live.key, ReleasePhase.phased(day: 1, isPaused: false).key]

    /// Every version's first live day this Mac saw, and each app's
    /// version as last seen.
    var liveDates: ChangeLiveDates {
        Self.liveDates(archive)
    }

    static func liveDates(_ archive: ReleaseArchive) -> ChangeLiveDates {
        var dates = ChangeLiveDates()
        for (versionID, phases) in archive.seen {
            let live = phases.filter { livePhaseKeys.contains($0.key) }.map(\.value)
            if let first = live.min() { dates.versionLive[versionID] = first }
        }
        for (appID, snapshot) in archive.snapshots {
            dates.current[appID] = ChangeLiveDates.Current(
                versionID: snapshot.versionID, versionString: snapshot.versionString, isLive: livePhaseKeys.contains(snapshot.phaseKey)
            )
        }
        return dates
    }

    /// Shares the dates with the readings that don't pass their own.
    func publishLiveDates() {
        ChangeLiveDates.publish(liveDates)
    }
}
