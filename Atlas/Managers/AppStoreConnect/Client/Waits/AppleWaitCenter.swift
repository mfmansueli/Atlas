//
//  AppleWaitCenter.swift
//  Atlas
//

import Foundation
import Observation

/// Every section's wait when Apple asks for fewer requests (README-DS §35),
/// in one place: the sections read as always, and their reads stop here
/// (`AppStoreConnectClient.perform`).
///
/// - A read Apple refused isn't an error: it waits with the others of its
///   key and is asked again by itself.
/// - At the end of a wait one read goes alone, the open section's first.
///   Once Apple answers it, the rest follow in the same order; refused
///   again, the wait goes on.
/// - `visible` is what the pages show: a section says it waits once it has
///   had no answer for `delay`, and stops as soon as one arrives.
///
/// Pushes don't come through here: they have their own pause
/// (`RequestRateTracker`).
@MainActor
@Observable
final class AppleWaitCenter {
    /// The main window's.
    static let shared = AppleWaitCenter()

    /// How long a section goes without an answer before it says why.
    static let delay: TimeInterval = 5

    /// The sections that say they wait now. Several say the same time: it's
    /// one wait.
    private(set) var visible: [AppWorkspaceSection: AppleWait]

    /// The section on screen, whose reads go first.
    @ObservationIgnored var shownSection: () -> AppWorkspaceSection? = { nil }
    @ObservationIgnored private let now: @MainActor () -> Date
    @ObservationIgnored private let sleep: @Sendable (Duration) async throws -> Void

    @ObservationIgnored private var lastID = 0
    @ObservationIgnored private var reads: [Int: AppleWaitingRead] = [:]
    /// The reads behind a gate.
    @ObservationIgnored private var held: [Int: CheckedContinuation<Void, any Error>] = [:]
    /// By key.
    @ObservationIgnored private var gates: [String: AppleWaitGate] = [:]
    @ObservationIgnored private var pauses: [AppleWaitPause: AppleWait] = [:]
    @ObservationIgnored private var timer: Task<Void, Never>?

    init(
        now: @escaping @MainActor () -> Date = { Date() },
        sleep: @escaping @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) },
        visible: [AppWorkspaceSection: AppleWait] = [:]
    ) {
        self.now = now
        self.sleep = sleep
        self.visible = visible
    }

    /// How many reads wait for Apple to take requests again.
    var heldCount: Int { held.count }

    /// Whether `section` has a read that waits, said or not yet.
    func isWaiting(_ section: AppWorkspaceSection) -> Bool {
        reads.values.contains { $0.section == section && wait(of: $0) != nil }
    }

    // MARK: - Reading

    /// `ask`'s answer, asked again for as long as Apple refuses it for
    /// having had too many requests. `refusal` is what's known when it
    /// does. Any other error is thrown, and so is being cancelled.
    func answer<Value: Sendable>(
        as section: AppWorkspaceSection, keyID: String, url: URL? = nil,
        refusal: @Sendable () -> AppleRefusal,
        ask: () async throws -> Value
    ) async throws -> Value {
        let id = begin(AppleWaitingRead(section: section, keyID: keyID, url: url, since: now()))
        defer { end(id) }
        while true {
            try await waitForTurn(id, keyID: keyID)
            do {
                let value = try await ask()
                answered(keyID: keyID, by: id)
                return value
            } catch AppStoreConnectError.rateLimited {
                refused(refusal(), keyID: keyID, by: id)
            } catch let error as AppStoreConnectError {
                // Apple took the request, whatever it thought of it.
                answered(keyID: keyID, by: id)
                throw error
            }
        }
    }

    /// Waits until Apple takes the key's requests again, for who asks again
    /// itself. False at once when nothing waits.
    func outlast(as section: AppWorkspaceSection, keyID: String) async throws -> Bool {
        guard gates[keyID] != nil else { return false }
        let id = begin(AppleWaitingRead(section: section, keyID: keyID, url: nil, since: now()))
        defer { end(id) }
        try await waitForTurn(id, keyID: keyID)
        return true
    }

    // MARK: - What Apple says

    /// Apple took a request with this key. `id` is the waiting read it
    /// was; nil for one that doesn't wait here.
    func answered(keyID: String, by id: Int? = nil) {
        guard let gate = gates[keyID] else { return }
        // Not by one that was on its way when Apple began to refuse.
        guard gate.trying.map({ $0 == id }) ?? (now() >= gate.nextTry) else { return }
        gates[keyID] = nil
        for id in inOrder(keyID) { held.removeValue(forKey: id)?.resume() }
        update()
    }

    /// Apple refused a request with this key for having had too many.
    func refused(_ refusal: AppleRefusal, keyID: String, by _: Int? = nil) {
        let date = now()
        if var gate = gates[keyID] {
            // One that was on its way when Apple began to refuse.
            guard date >= gate.nextTry else { return }
            if date < gate.wait.until {
                gate.refusedEarly(at: date)
                gates[keyID] = gate
            } else {
                gates[keyID] = AppleWaitGate(refusal, at: date, after: gate)
            }
        } else {
            gates[keyID] = AppleWaitGate(refusal, at: date)
        }
        update()
    }

    /// One request is held back for `duration`, for a limit per minute.
    func pause(_ pause: AppleWaitPause, for duration: Duration) {
        let date = now()
        let wait = AppleWait(from: date, until: date.addingTimeInterval(duration / .seconds(1)))
        pauses[pause] = pauses[pause].map { wait.going(since: $0.startedAt) } ?? wait
        update()
    }

    /// That request ended, well or not.
    func ended(_ pause: AppleWaitPause) {
        guard pauses.removeValue(forKey: pause) != nil else { return }
        update()
    }

    // MARK: - Turns

    private func begin(_ read: AppleWaitingRead) -> Int {
        lastID += 1
        reads[lastID] = read
        update()
        return lastID
    }

    private func end(_ id: Int) {
        guard let read = reads.removeValue(forKey: id) else { return }
        // It ended without finding out (cancelled, no network): another's
        // turn.
        if gates[read.keyID]?.trying == id { gates[read.keyID]?.trying = nil }
        update()
    }

    private func waitForTurn(_ id: Int, keyID: String) async throws {
        try Task.checkCancellation()
        guard gates[keyID] != nil else { return }
        try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                held[id] = continuation
                update()
            }
        } onCancel: {
            Task { @MainActor in self.held.removeValue(forKey: id)?.resume(throwing: CancellationError()) }
        }
    }

    /// The key's reads that wait, the open section's first.
    private func inOrder(_ keyID: String) -> [Int] {
        let shown = shownSection()
        return held.keys
            .filter { reads[$0]?.keyID == keyID }
            .sorted { one, other in
                let isFirst = reads[one]?.section == shown
                return isFirst == (reads[other]?.section == shown) ? one < other : isFirst
            }
    }

    // MARK: - Time

    /// Gives the turn to whoever finds out whether a wait is over, and says
    /// who waits. Runs when something changes and when time does; the tests
    /// call it after moving the clock.
    func update() {
        let date = now()
        for (keyID, gate) in gates where gate.trying == nil && date >= gate.nextTry {
            if let id = inOrder(keyID).first {
                gates[keyID]?.trying = id
                held.removeValue(forKey: id)?.resume()
            } else if date >= gate.wait.until {
                // Over, and nobody waited for it.
                gates[keyID] = nil
            }
        }
        let change = show(at: date)
        let turn = gates.compactMap { keyID, gate in
            gate.trying == nil ? (inOrder(keyID).isEmpty ? gate.wait.until : gate.nextTry) : nil
        }.min()
        wake(at: [change, turn].compactMap(\.self).min(), from: date)
    }

    /// Says who waits at `date`; returns when that changes by itself.
    private func show(at date: Date) -> Date? {
        var shown: [AppWorkspaceSection: AppleWait] = [:]
        var changes: [Date] = []
        for read in reads.values {
            guard let wait = wait(of: read)?.told(at: date) else { continue }
            let due = read.since.addingTimeInterval(Self.delay)
            guard due <= date || gates[read.keyID]?.toldBy.contains(read.section) == true else {
                changes.append(due)
                continue
            }
            gates[read.keyID]?.toldBy.insert(read.section)
            // The key's wait says more than one request's.
            if let other = shown[read.section], other.until >= wait.until { continue }
            shown[read.section] = wait
            if let change = wait.nextChange { changes.append(change) }
        }
        if visible != shown { visible = shown }
        return changes.min()
    }

    private func wait(of read: AppleWaitingRead) -> AppleWait? {
        gates[read.keyID]?.wait ?? read.url.flatMap { pauses[AppleWaitPause(keyID: read.keyID, url: $0)] }
    }

    private func wake(at next: Date?, from date: Date) {
        timer?.cancel()
        timer = next.map { next in
            Task { [weak self, sleep] in
                // Not a hair before the time it's for.
                try? await sleep(.seconds(max(0, next.timeIntervalSince(date)) + 0.05))
                guard !Task.isCancelled else { return }
                self?.update()
            }
        }
    }
}
