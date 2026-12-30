//
//  StoreSearchCacheTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// A day's answers, in memory and in files of a temporary folder.
@Suite("StoreSearchCache")
struct StoreSearchCacheTests {
    private let start = StoreSearchFixtures.date
    private let query = StoreSearchQuery("mood", country: "US")

    private func directory() -> URL {
        FileManager.default.temporaryDirectory.appending(path: "StoreSearchCacheTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    }

    @Test func anAnswerIsKeptForADay() async {
        let cache = StoreSearchCache(directory: nil)
        let answer = StoreSearchFixtures.answer([(name: "Moodline", ratings: 5)])
        await cache.keep(answer, for: query)
        #expect(await cache.answer(for: query, at: start.addingTimeInterval(23 * 3600)) == answer)
        #expect(await cache.answer(for: query, at: start.addingTimeInterval(24 * 3600)) == nil)
        #expect(await cache.answer(for: query, at: start.addingTimeInterval(-60)) == nil, "The clock went back")
        #expect(await cache.answer(for: StoreSearchQuery("mood", country: "GB"), at: start) == nil)
        #expect(await cache.answer(for: StoreSearchQuery("mood", country: "US", kind: .mac), at: start) == nil)
    }

    @Test func filesAreReadByTheNextLaunchAndOldAnswersLeave() async throws {
        let directory = directory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let answer = StoreSearchFixtures.answer([(name: "Moodline", ratings: 5)])
        await StoreSearchCache(directory: directory).keep(answer, for: query)
        let next = StoreSearchCache(directory: directory)
        #expect(await next.answer(for: query, at: start.addingTimeInterval(60)) == answer)

        let later = StoreSearchFixtures.answer([(name: "Daybook", ratings: 1)], at: start.addingTimeInterval(30 * 3600))
        await next.keep(later, for: StoreSearchQuery("diary", country: "US"))
        let text = try String(contentsOf: directory.appending(path: "US-software.json"), encoding: .utf8)
        #expect(text.contains("Daybook"))
        #expect(!text.contains("Moodline"), "A day-old answer isn't kept")
    }
}
