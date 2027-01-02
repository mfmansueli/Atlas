//
//  AppStoreConnectReads.swift
//  Atlas
//

import Foundation
import Synchronization

/// The reads on their way to App Store Connect, and the few answers kept
/// for a moment. The sections of an app show some of the same things, and
/// opening it reads several at once:
///
/// - The same read asked twice while the first is on its way is one
///   request. Each caller can stop waiting without stopping it for the
///   others; an error reaches them all and isn't kept.
/// - An answer to a `.shared` read is kept for `lifetime`, for callers
///   that said they take one (`takesKept`). Anyone else asks Apple, and
///   what Apple answers them replaces it.
///
/// A write, Refresh, and a key that's replaced or removed empty it
/// (`forget()`). Kept in memory only.
final class AppStoreConnectReads: Sendable {
    typealias Answer = (data: Data, response: HTTPURLResponse)

    /// The window's: every section and every push of this launch.
    static let shared = AppStoreConnectReads()

    /// How long an answer is kept: enough to open an app and go through
    /// its sections, too short to hide for long what someone changed in
    /// App Store Connect meanwhile.
    static let lifetime: TimeInterval = 3 * 60

    /// Two reads with the same key get the same answer.
    struct Key: Hashable {
        var keyID: String
        var url: URL
        /// The format asked for: a report's file isn't its JSON.
        var accept: String?
        var kind: AppStoreConnectReadKind
    }

    /// One request and who waits for it.
    private struct Run {
        var key: Key
        var startedAt: Date
        var waiting: [Int: CheckedContinuation<Answer, any Error>] = [:]
        var task: Task<Void, Never>?
    }

    private struct Kept {
        var answer: Answer
        var readAt: Date

        /// Not when the clock went back since.
        func isFresh(at date: Date) -> Bool {
            date >= readAt && !isOld(at: date)
        }

        func isOld(at date: Date) -> Bool {
            date.timeIntervalSince(readAt) >= AppStoreConnectReads.lifetime
        }
    }

    private struct State {
        var lastID = 0
        var runs: [Int: Run] = [:]
        /// The run that answers each read now. A write leaves the runs
        /// before it out: what they bring may be from before it.
        var current: [Key: Int] = [:]
        var kept: [Key: Kept] = [:]
        /// Callers that aren't waiting yet. One that's cancelled first is
        /// taken out, and finds out when it gets to wait.
        var arriving: Set<Int> = []

        mutating func nextID() -> Int {
            lastID += 1
            return lastID
        }
    }

    private let state = Mutex(State())

    /// How many callers wait for an answer.
    var waitingCount: Int {
        state.withLock { state in state.runs.values.reduce(0) { $0 + $1.waiting.count } }
    }

    /// The answer to `key`: the kept one when `takesKept`, the one on its
    /// way, or what `read` brings.
    func answer(
        to key: Key, at date: Date, takesKept: Bool = false, read: @escaping @Sendable () async throws -> Answer
    ) async throws -> Answer {
        if takesKept, let kept = kept(key, at: date) { return kept }
        let caller = state.withLock { state in
            let id = state.nextID()
            state.arriving.insert(id)
            return id
        }
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { continuation in
                let isWaiting = wait(continuation, caller: caller, for: key, at: date, read: read)
                if !isWaiting { continuation.resume(throwing: CancellationError()) }
            }
        } onCancel: {
            leave(caller)
        }
    }

    /// The answer kept for `key`, while it's fresh.
    func kept(_ key: Key, at date: Date) -> Answer? {
        guard let kept = state.withLock({ $0.kept[key] }), kept.isFresh(at: date) else { return nil }
        return kept.answer
    }

    /// Something changed, or may have: nothing read until now answers a
    /// read from now on. Who already waits still gets their answer.
    func forget() {
        #if DEBUG
        AppStoreConnectRequestLog.noteForgotten()
        #endif
        state.withLock { state in
            state.current = [:]
            state.kept = [:]
        }
    }

    // MARK: - Waiting

    /// Puts the caller behind the run on its way, or starts one. False when
    /// the caller was cancelled before it got here.
    private func wait(
        _ continuation: CheckedContinuation<Answer, any Error>, caller: Int, for key: Key, at date: Date,
        read: @escaping @Sendable () async throws -> Answer
    ) -> Bool {
        state.withLock { state in
            guard state.arriving.remove(caller) != nil else { return false }
            if let id = state.current[key] {
                state.runs[id]?.waiting[caller] = continuation
                return true
            }
            let id = state.nextID()
            var run = Run(key: key, startedAt: date, waiting: [caller: continuation])
            // Its own task: the caller that started it may leave first.
            run.task = Task {
                do {
                    let answer = try await read()
                    self.finish(id, with: .success(answer))
                } catch {
                    self.finish(id, with: .failure(error))
                }
            }
            state.runs[id] = run
            state.current[key] = id
            return true
        }
    }

    /// The caller was cancelled: it stops waiting at once. The request is
    /// cancelled too once nobody waits for it.
    private func leave(_ caller: Int) {
        let left = state.withLock { state -> (continuation: CheckedContinuation<Answer, any Error>, task: Task<Void, Never>?)? in
            if state.arriving.remove(caller) != nil { return nil }
            guard let id = state.runs.first(where: { $0.value.waiting[caller] != nil })?.key,
                  let continuation = state.runs[id]?.waiting.removeValue(forKey: caller) else { return nil }
            guard state.runs[id]?.waiting.isEmpty == true, let run = state.runs.removeValue(forKey: id) else { return (continuation, nil) }
            if state.current[run.key] == id { state.current[run.key] = nil }
            return (continuation, run.task)
        }
        left?.task?.cancel()
        left?.continuation.resume(throwing: CancellationError())
    }

    /// Hands the run's answer to everyone who waits, and keeps it when it's
    /// one sections share and nothing was forgotten since it was asked.
    private func finish(_ id: Int, with result: Result<Answer, any Error>) {
        let waiting = state.withLock { state -> [CheckedContinuation<Answer, any Error>] in
            guard let run = state.runs.removeValue(forKey: id) else { return [] }
            if state.current[run.key] == id {
                state.current[run.key] = nil
                if run.key.kind == .shared, case let .success(answer) = result {
                    // Only the old ones go: reads run side by side, and one
                    // asked after this one may have answered before it.
                    state.kept = state.kept.filter { !$0.value.isOld(at: run.startedAt) }
                    state.kept[run.key] = Kept(answer: answer, readAt: run.startedAt)
                }
            }
            return Array(run.waiting.values)
        }
        for continuation in waiting {
            continuation.resume(with: result)
        }
    }
}
