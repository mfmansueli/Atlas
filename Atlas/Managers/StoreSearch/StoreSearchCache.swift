//
//  StoreSearchCache.swift
//  Atlas
//

import Foundation

/// A day's answers of the public search, so looking at the same words again
/// asks Apple nothing. One file per country and kind of app in the caches
/// folder, which Settings → Privacy & Data clears.
actor StoreSearchCache {
    static let shared = StoreSearchCache(directory: URL.cachesDirectory.appending(path: "Atlas/StoreSearch", directoryHint: .isDirectory))

    /// How long an answer is kept.
    static let lifetime: TimeInterval = 24 * 60 * 60

    /// Nil keeps the answers in memory only.
    private let directory: URL?
    private var answers: [String: [String: StoreSearchAnswer]] = [:]

    init(directory: URL?) {
        self.directory = directory
    }

    /// The answer for `query` if it's under a day old at `date`.
    func answer(for query: StoreSearchQuery, at date: Date) -> StoreSearchAnswer? {
        guard let answer = loaded(Self.name(of: query))[query.word], Self.isFresh(answer, at: date) else { return nil }
        return answer
    }

    /// Keeps the answer and drops the ones older than a day.
    func keep(_ answer: StoreSearchAnswer, for query: StoreSearchQuery) {
        let name = Self.name(of: query)
        var kept = loaded(name).filter { Self.isFresh($0.value, at: answer.date) }
        kept[query.word] = answer
        answers[name] = kept
        guard let file = file(named: name), let data = try? JSONEncoder().encode(kept) else { return }
        try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: file, options: .atomic)
    }

    private static func isFresh(_ answer: StoreSearchAnswer, at date: Date) -> Bool {
        answer.date <= date && date.timeIntervalSince(answer.date) < lifetime
    }

    /// "US-software".
    private static func name(of query: StoreSearchQuery) -> String {
        "\(query.country)-\(query.kind.rawValue)"
    }

    private func loaded(_ name: String) -> [String: StoreSearchAnswer] {
        if let kept = answers[name] { return kept }
        let data = file(named: name).flatMap { try? Data(contentsOf: $0) }
        let kept = data.flatMap { try? JSONDecoder().decode([String: StoreSearchAnswer].self, from: $0) } ?? [:]
        answers[name] = kept
        return kept
    }

    private func file(named name: String) -> URL? {
        directory?.appending(path: "\(name).json")
    }
}
