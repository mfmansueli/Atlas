//
//  SampleFolder.swift
//  Atlas
//

import Foundation

/// Where the Sample App keeps what the person changed in it, on this Mac
/// only: its queue, history, stores and answers. Start Over puts the folder
/// aside, so its Undo can bring it back; the next Start Over, or quitting,
/// lets the old one go.
struct SampleFolder: Sendable {
    /// nil keeps everything in memory (tests and DEBUG scenes).
    var root: URL?

    static var live: SampleFolder {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return SampleFolder(root: nil) }
        #endif
        return SampleFolder(root: URL.applicationSupportDirectory.appending(path: "Atlas/Sample", directoryHint: .isDirectory))
    }

    /// A file or folder of the sample's; nil in memory.
    func url(_ path: String) -> URL? {
        root?.appending(path: path)
    }

    /// Whether the sample already saved `path`.
    func has(_ path: String) -> Bool {
        url(path).map { FileManager.default.fileExists(atPath: $0.path(percentEncoded: false)) } ?? false
    }

    // MARK: - Dates

    /// Moves every date the sample saved on `day` by the days until
    /// `today`: reopened a week later, a review from yesterday is still
    /// from yesterday, as the made-up data around it is.
    func age(from day: Date, to today: Date) {
        let calendar = Calendar.gmtGregorian
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: day), to: calendar.startOfDay(for: today)).day ?? 0
        guard days != 0, let root, let files = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil) else { return }
        for case let file as URL in files where file.pathExtension == "json" {
            guard let text = try? String(contentsOf: file, encoding: .utf8) else { continue }
            try? Self.moving(text, by: days).write(to: file, atomically: true, encoding: .utf8)
        }
    }

    /// `text` with each JSON date value ("2026-11-16T12:00:00Z") `days` later.
    static func moving(_ text: String, by days: Int) -> String {
        text.replacing(#/"\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}Z"/#) { match in
            let written = String(match.output.dropFirst().dropLast())
            guard let date = try? Date(written, strategy: .iso8601) else { return String(match.output) }
            return "\"\(date.addingTimeInterval(Double(days) * 86400).formatted(.iso8601))\""
        }
    }

    // MARK: - Start Over

    private var previous: URL? {
        root.map { $0.deletingLastPathComponent().appending(path: "SampleBeforeStartOver", directoryHint: .isDirectory) }
    }

    /// Puts what's there aside for Undo.
    func setAside() {
        guard let root, let previous else { return }
        let files = FileManager.default
        try? files.removeItem(at: previous)
        try? files.moveItem(at: root, to: previous)
    }

    /// Undo: what was set aside comes back.
    func bringBack() {
        guard let root, let previous else { return }
        let files = FileManager.default
        guard files.fileExists(atPath: previous.path(percentEncoded: false)) else { return }
        try? files.removeItem(at: root)
        try? files.moveItem(at: previous, to: root)
    }

    /// Undo is gone: so is what it kept.
    func forgetPrevious() {
        guard let previous else { return }
        try? FileManager.default.removeItem(at: previous)
    }
}
