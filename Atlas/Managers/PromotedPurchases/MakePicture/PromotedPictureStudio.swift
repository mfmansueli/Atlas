//
//  PromotedPictureStudio.swift
//  Atlas
//

import Foundation
import Observation

/// Every Make the Picture… run. It outlives the sheet, so the person can
/// close it and choose later: the page and the menu bar say when the
/// pictures are there.
/// JSON in Application Support when given a directory; in memory otherwise
/// (tests, DEBUG scenes).
@MainActor
@Observable
final class PromotedPictureStudio {
    static let shared = PromotedPictureStudio(directory: sharedDirectory)

    private static var sharedDirectory: URL? {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return nil }
        #endif
        return URL.applicationSupportDirectory.appending(path: "Atlas/PromotedPictureRuns")
    }

    private(set) var runs: [PromotedPictureRun.Key: PromotedPictureRun] = [:]
    /// The app whose Promoted page is on screen: the person sees its runs
    /// there.
    private(set) var watchedAppID: StoreApp.ID?
    /// False while the main window is closed: its page is still there, and
    /// nobody sees it.
    @ObservationIgnored var isWindowShown: @MainActor () -> Bool = { true }
    /// Pictures are ready and the person isn't on the page.
    @ObservationIgnored var onReady: (@MainActor (PromotedPictureRun) -> Void)?
    @ObservationIgnored private let directory: URL?

    init(directory: URL? = nil, runs: [PromotedPictureRun] = []) {
        self.directory = directory
        let saved = directory.flatMap { Self.read(at: Self.file(in: $0)) } ?? []
        for run in saved + runs { self.runs[run.key] = run }
        // The session Atlas started ended with the last launch; a prompt
        // pasted elsewhere keeps going.
        for run in saved where run.step == .making && run.isStartedByAtlas { ended(run.key) }
    }

    func run(appID: StoreApp.ID, owner: PromotedPurchaseOwner) -> PromotedPictureRun? {
        runs[PromotedPictureRun.Key(appID: appID, owner: owner)]
    }

    func runs(for appID: StoreApp.ID) -> [PromotedPictureRun] {
        Self.inOrder(runs.values.filter { $0.key.appID == appID })
    }

    /// Oldest first, and always the same for two started together.
    private static func inOrder(_ runs: [PromotedPictureRun]) -> [PromotedPictureRun] {
        runs.sorted { ($0.startedAt, $0.key.owner.key) < ($1.startedAt, $1.key.owner.key) }
    }

    /// Runs being drawn: the menu bar's working icon.
    func workingRuns(at date: Date) -> [PromotedPictureRun] {
        Self.inOrder(runs.values.filter { $0.isWorking(at: date) })
    }

    /// Runs that ended while the person was elsewhere: the menu bar's
    /// "Needs you" lines.
    func newsRuns(for appID: StoreApp.ID) -> [PromotedPictureRun] {
        runs(for: appID).filter { $0.isNews && !isSeen($0.key) }
    }

    /// The app's Promoted page is on screen: what ended there is seen.
    func watch(_ appID: StoreApp.ID) {
        watchedAppID = appID
        guard isWindowShown() else { return }
        for key in runs.keys where key.appID == appID {
            update(key) { if $0.isNews { $0.seenStep = $0.step } }
        }
    }

    /// The page left the screen, unless another app's took its place.
    func stopWatching(_ appID: StoreApp.ID) {
        if watchedAppID == appID { watchedAppID = nil }
    }

    private func isSeen(_ key: PromotedPictureRun.Key) -> Bool {
        key.appID == watchedAppID && isWindowShown()
    }

    /// A new run, in place of the one there was.
    func begin(_ run: PromotedPictureRun) {
        runs[run.key] = run
        save()
    }

    /// A picture arrived; the last one ends the run. False when nobody asked
    /// for one.
    @discardableResult
    func add(_ picture: PromotedPictureProposal, to key: PromotedPictureRun.Key) -> Bool {
        guard let run = runs[key], run.step != .failed else { return false }
        update(key) { run in
            guard !run.pictures.contains(where: { $0.file.checksum == picture.file.checksum }) else { return }
            run.pictures.append(picture)
            if run.pictures.count >= PromotedPictureRun.expectedCount { run.step = .ready }
        }
        return true
    }

    /// The assistant is done: what arrived can be chosen, or nothing did.
    func ended(_ key: PromotedPictureRun.Key) {
        update(key) { run in
            guard run.step == .making else { return }
            run.step = run.pictures.isEmpty ? .failed : .ready
        }
    }

    /// The launcher's word that a Claude Code session ended. Stopped by the
    /// person before the first picture, nothing went wrong: the run goes.
    func claudeRunEnded(_ session: ClaudeCodeRun) {
        guard case let .promotedPicture(productID) = session.purpose,
              let run = runs.values.first(where: { $0.key.appID == session.appID && $0.productID == productID })
        else { return }
        if session.phase == .stopped, run.step == .making, run.pictures.isEmpty {
            remove(run.key)
        } else {
            ended(run.key)
        }
    }

    /// One was picked, or the person wants none.
    func remove(_ key: PromotedPictureRun.Key) {
        guard runs[key] != nil else { return }
        runs[key] = nil
        save()
    }

    private func update(_ key: PromotedPictureRun.Key, _ change: (inout PromotedPictureRun) -> Void) {
        guard var run = runs[key] else { return }
        change(&run)
        guard run != runs[key] else { return }
        let isReadyNow = run.step == .ready && runs[key]?.step == .making
        if run.isNews, isSeen(key) { run.seenStep = run.step }
        runs[key] = run
        save()
        if isReadyNow, run.isNews { onReady?(run) }
    }

    // MARK: - Files

    private func save() {
        guard let directory else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? encoder.encode(runs.values.sorted { $0.startedAt < $1.startedAt }).write(to: Self.file(in: directory), options: .atomic)
    }

    private static func file(in directory: URL) -> URL {
        directory.appending(path: "runs.json")
    }

    private static func read(at url: URL) -> [PromotedPictureRun]? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode([PromotedPictureRun].self, from: data)
    }
}
