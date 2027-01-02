//
//  SampleLedger.swift
//  Atlas
//

import Foundation

/// The Sample App's stand-in for App Store Connect: what was pushed and
/// submitted in it. The sample's services lay these values over the made-up
/// ones, so a pushed text or price shows as the app's own, now and after
/// Atlas is opened again.
@MainActor
final class SampleLedger {
    private(set) var record: SampleRecord
    private let url: URL?

    init(folder: SampleFolder, day: Date = .now) {
        url = folder.url("sample.json")
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let saved = url.flatMap { try? Data(contentsOf: $0) }.flatMap { try? decoder.decode(SampleRecord.self, from: $0) }
        record = saved ?? SampleRecord(day: day)
    }

    /// The sample's dates move on with `day`.
    func moveOn(to day: Date) {
        record.day = day
        save()
    }

    // MARK: - Pushes

    /// Keeps a pushed change; a later one of the same field replaces it.
    func keep(_ change: PendingChange) {
        let change = completed(change)
        record.pushed.removeAll { $0.id == change.id }
        record.pushed.append(change)
        save()
    }

    /// The pushed changes whose ID starts with `prefix`, oldest first.
    func pushed(_ prefix: String) -> [PendingChange] {
        record.pushed.filter { $0.id.hasPrefix(prefix) }
    }

    func setNominations(_ nominations: [Nomination]) {
        record.nominations = nominations
        save()
    }

    // MARK: - App Review

    /// Follows `state`: every submission and answer is saved.
    func follow(_ state: SampleReleaseState) {
        state.phase = record.phase
        state.review?.submissions = record.submissions
        state.finished = record.finished
        state.approved = record.approved
        state.takenBack = record.takenBack
        if let type = record.releaseType {
            state.setRelease(ReleaseTiming(releaseType: type, earliestReleaseDate: record.releaseDate), isPhased: record.isPhased)
        }
        state.onChange = { [weak self, weak state] in
            guard let self, let state else { return }
            record.phase = state.phase
            record.submissions = state.review?.submissions ?? []
            record.finished = state.finished
            record.approved = state.approved
            record.takenBack = state.takenBack
            record.releaseType = state.timing.releaseType
            record.releaseDate = state.timing.date
            record.isPhased = state.isPhased
            save()
        }
    }

    // MARK: - File

    func save() {
        guard let url else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? encoder.encode(record).write(to: url, options: .atomic)
    }
}
