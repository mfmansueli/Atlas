//
//  ReviewRiskCenter.swift
//  Atlas
//

import Foundation

/// The App Review risks of every app: runs the checks (`check`), keeps
/// the last report per app, and remembers dismissals and what assistants
/// confirmed or cleared, in Application Support/Atlas/ReviewRisks.
///
/// A check reads the app (`ReviewRiskRead`), which is kept while Atlas is
/// open, and lays what waits in Review & Push on top. When only the queue
/// changed (`follow`), the last step runs again and Apple is asked nothing.
/// Each app has one run at a time: whoever asks meanwhile waits for it, and
/// it goes round again when the queue, a Refresh or an assistant's word
/// overtook it, so an answer made from older facts is never kept over a
/// newer one.
@MainActor
@Observable
final class ReviewRiskCenter: AppKeyedStore {
    static let shared = ReviewRiskCenter(directory: sharedDirectory)

    static var defaultDirectory: URL {
        URL.applicationSupportDirectory.appending(path: "Atlas/ReviewRisks")
    }

    private static var sharedDirectory: URL? {
        #if DEBUG
        if UnitTestHost.isRunning || DebugScene.requestedID != nil { return nil }
        #endif
        return defaultDirectory
    }

    /// A report younger than this is reused unless a refresh is asked for.
    static let freshness: TimeInterval = 10 * 60
    /// How long a changed queue settles before the checks run again, so
    /// twelve languages accepted in a row are one run.
    static let settleDelay: Duration = .milliseconds(400)
    /// The apps whose read is kept, the last ones read.
    static let keptReads = 4

    private var entries: [StoreApp.ID: ReviewRiskLedgerEntry] = [:]
    /// Apps whose check is running now, from the change that set it off:
    /// their last report is about to be replaced.
    private(set) var checking: Set<StoreApp.ID> = []
    @ObservationIgnored private let directory: URL?
    @ObservationIgnored var now: () -> Date = { .now }
    /// Waits for a changed queue to settle; tests decide when.
    @ObservationIgnored var settle: @MainActor () async -> Void = { try? await Task.sleep(for: ReviewRiskCenter.settleDelay) }

    @ObservationIgnored private var runs: [StoreApp.ID: Run] = [:]
    /// What the last checks read, by app.
    @ObservationIgnored private var reads: [StoreApp.ID: ReviewRiskRead] = [:]
    /// When Refresh or a push last made every read out of date.
    @ObservationIgnored private var forgottenAt: Date?
    #if DEBUG
    /// Apps whose report is a scene's.
    @ObservationIgnored private var canned: Set<StoreApp.ID> = []
    #endif

    /// One app's check under way.
    private struct Run {
        let id = UUID()
        var task: Task<Void, Never>?
        /// The read going on now.
        var reading: Task<ReviewRiskRead?, Never>?
        /// Goes up when what was read, or is being read, no longer counts.
        var round = 0
        /// Someone waits for the answer (the first check, an assistant):
        /// it's given with its gaps. Following the queue keeps the last
        /// report when Apple can't be read.
        var isAsked = false
    }

    init(directory: URL? = nil) {
        self.directory = directory
    }

    // MARK: - Reading

    func entry(for appID: StoreApp.ID) -> ReviewRiskLedgerEntry {
        if let entry = entries[appID] { return entry }
        let entry = directory.flatMap { Self.read(at: Self.file(appID, in: $0)) } ?? ReviewRiskLedgerEntry()
        entries[appID] = entry
        return entry
    }

    /// The last report, with dismissals made since applied.
    func lastReport(for appID: StoreApp.ID) -> ReviewRiskReport? {
        let entry = entry(for: appID)
        guard var report = entry.lastReport else { return nil }
        let hidden = Set(entry.dismissed.keys).union(entry.cleared.keys)
        let before = report.risks.count
        report.risks.removeAll { hidden.contains($0.id) }
        report.dismissedCount += before - report.risks.count
        return report
    }

    func isFresh(_ appID: StoreApp.ID) -> Bool {
        guard let checked = entry(for: appID).lastReport?.checkedAt else { return false }
        return now().timeIntervalSince(checked) < Self.freshness
    }

    /// Whether the last report is known to be out of date: something the
    /// checks read changed in Review & Push since (`stamp` is the queue's
    /// now), or the app was pushed or refreshed.
    func isBehind(_ appID: StoreApp.ID, stamp: @autoclosure () -> String) -> Bool {
        let entry = entry(for: appID)
        guard let checked = entry.lastReport?.checkedAt else { return false }
        if let forgottenAt, checked < forgottenAt { return true }
        guard let known = entry.queueStamp else { return false }
        return known != stamp()
    }

    // MARK: - Checking

    /// Runs every check on `app` and keeps the report. Without `refresh` a
    /// fresh one is reused, and when only Review & Push changed since, the
    /// checks run on what was read. A read going on already is waited for.
    @discardableResult
    func check(_ app: StoreApp, loader: ReviewRiskFactsLoader, refresh: Bool = false) async -> ReviewRiskReport {
        let isFresh = isFresh(app.id)
        if !refresh, isFresh, !isBehind(app.id, stamp: loader.queueStamp(for: app.id)), let report = lastReport(for: app.id) { return report }
        if refresh || !isFresh, runs[app.id]?.reading == nil { forgetRead(app.id) }
        start(app, loader: loader, settles: false)
        runs[app.id]?.isAsked = true
        await runs[app.id]?.task?.value
        // Started over meanwhile: nothing was checked.
        return lastReport(for: app.id) ?? ReviewRiskEngine.report(ReviewRiskFacts(appID: app.id, appName: app.name, now: now()), versionString: nil)
    }

    /// Review & Push changed, or what was read is out of date: the last
    /// report is made again once the queue settles, from what was read, or
    /// with one read when nothing is kept. `mayRead` false leaves the app
    /// out of date instead, until it's opened. An app never checked waits
    /// for its first check.
    func follow(_ app: StoreApp, loader: ReviewRiskFactsLoader, mayRead: Bool = true) {
        let entry = entry(for: app.id)
        guard entry.lastReport != nil else { return }
        // Not known what it was made from: not this.
        if entry.queueStamp == nil { update(app.id) { $0.queueStamp = "" } }
        guard mayRead || reads[app.id] != nil else { return }
        start(app, loader: loader, settles: true)
    }

    /// Refresh and a push: what was read no longer counts. A read going on
    /// stops, and its run reads again.
    func forgetReads() {
        forgottenAt = now()
        for appID in Set(reads.keys).union(runs.keys) {
            forgetRead(appID)
        }
    }

    private func forgetRead(_ appID: StoreApp.ID) {
        reads[appID] = nil
        runs[appID]?.round += 1
        runs[appID]?.reading?.cancel()
    }

    private func start(_ app: StoreApp, loader: ReviewRiskFactsLoader, settles: Bool) {
        #if DEBUG
        guard !canned.contains(app.id) else { return }
        #endif
        guard runs[app.id] == nil else { return }
        checking.insert(app.id)
        let run = Run()
        runs[app.id] = run
        // Its own task: closing the page that asked doesn't stop it.
        runs[app.id]?.task = Task {
            await self.run(app, loader: loader, settles: settles)
            if self.runs[app.id]?.id == run.id { self.end(app.id) }
        }
    }

    private func end(_ appID: StoreApp.ID) {
        runs[appID] = nil
        checking.remove(appID)
    }

    /// Until the report says what's true now.
    private func run(_ app: StoreApp, loader: ReviewRiskFactsLoader, settles: Bool) async {
        var settles = settles
        while !Task.isCancelled {
            if settles { await settle() }
            settles = false
            guard !Task.isCancelled, let run = runs[app.id] else { return }
            // Undone before it settled, or a push is taking the changes out
            // one by one: it's followed when it ends.
            if !run.isAsked, loader.changes.isPushing || !isBehind(app.id, stamp: loader.queueStamp(for: app.id)) { return }
            guard let read = await read(app, loader: loader, needsStorePage: !run.isAsked) else {
                guard let now = runs[app.id], now.round != run.round || now.isAsked != run.isAsked else { return }
                continue
            }
            let stamp = loader.queueStamp(for: app.id)
            let ledger = entry(for: app.id)
            let report = await report(from: loader.facts(for: app, from: read), readAt: read.readAt, ledger: ledger)
            guard !Task.isCancelled, runs[app.id]?.round == run.round, entry(for: app.id).hasSameVerdicts(as: ledger) else { continue }
            update(app.id) { entry in
                entry.lastReport = report
                entry.queueStamp = stamp
            }
            guard loader.queueStamp(for: app.id) != stamp else { return }
            runs[app.id]?.isAsked = false
            settles = true
        }
    }

    /// What's kept of `app`, else read now. Nil when that read no longer
    /// counts, or the store page it needs couldn't be read.
    private func read(_ app: StoreApp, loader: ReviewRiskFactsLoader, needsStorePage: Bool) async -> ReviewRiskRead? {
        if let kept = reads[app.id] { return kept }
        let round = runs[app.id]?.round
        let task = Task { await loader.read(app, needsStorePage: needsStorePage) }
        runs[app.id]?.reading = task
        let read = await task.value
        guard !Task.isCancelled, runs[app.id]?.reading == task else { return nil }
        runs[app.id]?.reading = nil
        guard let read, runs[app.id]?.round == round else { return nil }
        // Without the store page the next change tries again.
        if read.hasStorePage { keep(read, for: app.id) }
        return read
    }

    private func keep(_ read: ReviewRiskRead, for appID: StoreApp.ID) {
        reads[appID] = read
        while reads.count > Self.keptReads, let oldest = reads.min(by: { $0.value.readAt < $1.value.readAt })?.key {
            reads[oldest] = nil
        }
    }

    private func report(from facts: ReviewRiskFacts, readAt: Date, ledger: ReviewRiskLedgerEntry) async -> ReviewRiskReport {
        // Off the main thread: it reads every text in every language.
        var report = await Task.detached(priority: .userInitiated) {
            ReviewRiskEngine.report(facts, versionString: facts.version?.versionString, ledger: ledger)
        }.value
        report.checkedAt = readAt
        report.updatedAt = facts.now
        return report
    }

    // MARK: - The person and assistants

    /// The person's Dismiss: it stays out of every list until it changes
    /// (a new subject gets a new ID).
    func dismiss(_ riskID: String, for appID: StoreApp.ID) {
        update(appID) { $0.dismissed[riskID] = now() }
    }

    func restore(_ riskID: String, for appID: StoreApp.ID) {
        update(appID) { $0.dismissed[riskID] = nil }
    }

    /// An assistant confirmed a risk in the project.
    func report(_ risk: ReviewRisk, for appID: StoreApp.ID) {
        update(appID) { entry in
            entry.reported[risk.id] = risk
            entry.cleared[risk.id] = nil
            if var last = entry.lastReport {
                last.risks.removeAll { $0.id == risk.id }
                last.risks.append(risk)
                last.risks.sort(by: ReviewRisk.ordered)
                last.notChecked.removeAll { $0.check == risk.check }
                entry.lastReport = last
            }
        }
    }

    /// An assistant read the project and the risk isn't there.
    func clear(_ verdict: ReviewRiskVerdict, for appID: StoreApp.ID) {
        update(appID) { entry in
            entry.cleared[verdict.riskID] = verdict
            entry.reported[verdict.riskID] = nil
            if var last = entry.lastReport {
                last.risks.removeAll { $0.id == verdict.riskID }
                last.notChecked.removeAll { $0.check == verdict.check }
                entry.lastReport = last
            }
        }
    }

    #if DEBUG
    /// A canned check, for scenes and tests. One that `stays` is never made
    /// again: the scene's app has nothing true to check.
    func load(_ report: ReviewRiskReport?, for appID: StoreApp.ID, stays: Bool = false) {
        if stays { canned.insert(appID) }
        update(appID) { entry in
            entry.lastReport = report
            entry.queueStamp = nil
        }
    }
    #endif

    // MARK: - Saving

    private func update(_ appID: StoreApp.ID, _ change: (inout ReviewRiskLedgerEntry) -> Void) {
        var entry = entry(for: appID)
        change(&entry)
        entries[appID] = entry
        guard let directory else { return }
        Self.write(entry, to: Self.file(appID, in: directory))
    }

    private static func file(_ appID: StoreApp.ID, in directory: URL) -> URL {
        directory.appending(path: "\(appID).json")
    }

    private static func read(at url: URL) -> ReviewRiskLedgerEntry? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(ReviewRiskLedgerEntry.self, from: data)
    }

    private static func write(_ entry: ReviewRiskLedgerEntry, to url: URL) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(entry) else { return }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: url, options: .atomic)
    }

    // MARK: - Start Over in the Sample App

    func takeOut(_ appID: StoreApp.ID) -> @MainActor () -> Void {
        let kept = entry(for: appID)
        stop(appID)
        update(appID) { $0 = ReviewRiskLedgerEntry() }
        return {
            self.stop(appID)
            self.update(appID) { $0 = kept }
        }
    }

    /// A run over the sample as it was has nothing to say about the new one.
    private func stop(_ appID: StoreApp.ID) {
        runs[appID]?.reading?.cancel()
        runs[appID]?.task?.cancel()
        end(appID)
        reads[appID] = nil
    }
}
