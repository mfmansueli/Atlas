//
//  SectionPrefetcherTests.swift
//  AtlasTests
//

import Foundation
import Synchronization
import Testing
@testable import Atlas

@MainActor
@Suite("SectionPrefetcher")
struct SectionPrefetcherTests {
    private let app = DebugFixtures.lumen
    private let models = WorkspaceSectionModels()

    /// What the shown section is, changeable from inside a read.
    @MainActor
    private final class Screen {
        var section: AppWorkspaceSection
        init(_ section: AppWorkspaceSection) { self.section = section }
    }

    /// The waits the prefetcher asked for.
    private final class Waits: Sendable {
        private let durations = Mutex<[Duration]>([])
        var all: [Duration] { durations.withLock { $0 } }
        func note(_ duration: Duration) { durations.withLock { $0.append(duration) } }
    }

    /// Holds a read until the test lets it finish.
    @MainActor
    private final class Gate {
        private var continuation: CheckedContinuation<Void, Never>?
        private var isOpen = false

        func wait() async {
            guard !isOpen else { return }
            await withCheckedContinuation { continuation = $0 }
        }

        func open() {
            isOpen = true
            continuation?.resume()
            continuation = nil
        }
    }

    /// One section at a time, for the tests about what stops or skips a
    /// read; the app reads `SectionPrefetcher.width`.
    private func prefetcher(width: Int = 1, sleep: @escaping @Sendable (Duration) async throws -> Void = { _ in }) -> SectionPrefetcher {
        SectionPrefetcher(models: models, settleDelay: .seconds(1), width: width, sleep: sleep)
    }

    private func run(
        _ warmer: FakeSectionWarmer,
        shown: Screen = Screen(.overview),
        quota: @escaping () -> AppStoreConnectRateLimit? = { nil },
        minute: @escaping () -> AppStoreConnectMinuteCount? = { nil },
        prefetcher: SectionPrefetcher? = nil
    ) async {
        await (prefetcher ?? self.prefetcher()).prefetch(
            app, refreshCount: 0, using: warmer, shown: { shown.section }, quota: quota, minute: minute
        )
    }

    @Test func readsEverySectionButTheOneOnScreenInTheSidebarsOrder() async {
        let warmer = FakeSectionWarmer()
        await run(warmer, shown: Screen(.storePage))
        #expect(warmer.warmed == AppWorkspaceSection.allCases.filter { $0 != .storePage })
    }

    /// A long read doesn't hold the next sections, and no more than two
    /// run at once.
    @Test func twoSectionsAreReadAtOnce() async {
        let warmer = FakeSectionWarmer()
        let gate = Gate()
        var running = 0
        var most = 0
        warmer.onWarm = { section in
            running += 1
            most = max(most, running)
            // The Store Page takes as long as all the others together.
            if section == .storePage { await gate.wait() } else { await Task.yield() }
            if section == AppWorkspaceSection.allCases.last { gate.open() }
            running -= 1
        }
        await run(warmer, prefetcher: prefetcher(width: SectionPrefetcher.width))
        #expect(Set(warmer.warmed) == Set(AppWorkspaceSection.allCases).subtracting([.overview]))
        #expect(warmer.warmed.count == AppWorkspaceSection.allCases.count - 1)
        #expect(most == 2)
    }

    @Test func whatTheSectionsReadIsKeptForTheApp() async {
        let warmer = FakeSectionWarmer()
        await run(warmer)
        #expect(!models.models(for: app.id).needsLoad(.subscriptionPricing, refreshCount: 0))
    }

    @Test func freshSectionsAreLeftAlone() async {
        let warmer = FakeSectionWarmer(fresh: [.storePage, .reviews])
        await run(warmer)
        #expect(!warmer.warmed.contains(.storePage))
        #expect(!warmer.warmed.contains(.reviews))
        #expect(warmer.warmed.contains(.appInformation))
    }

    @Test func theSectionOnScreenIsAskedBeforeEachRead() async {
        let screen = Screen(.overview)
        let warmer = FakeSectionWarmer()
        // The person opens App Information while the Store Page is read.
        warmer.onWarm = { section in if section == .storePage { screen.section = .appInformation } }
        await run(warmer, shown: screen)
        #expect(warmer.warmed.contains(.overview) == false)
        #expect(warmer.warmed.contains(.storePage))
        #expect(!warmer.warmed.contains(.appInformation))
    }

    @Test func waitsTheSettleDelayBeforeReading() async {
        let waits = Waits()
        let warmer = FakeSectionWarmer()
        await run(warmer, prefetcher: prefetcher { waits.note($0) })
        #expect(waits.all == [.seconds(1)])
        #expect(SectionPrefetcher.settleDelay == .seconds(1))
    }

    @Test func readsNothingWhenTheAppChangesDuringTheWait() async {
        let warmer = FakeSectionWarmer()
        await run(warmer, prefetcher: prefetcher { _ in throw CancellationError() })
        #expect(warmer.warmed.isEmpty)
    }

    @Test func stopsBetweenSectionsOnceCancelled() async {
        let warmer = FakeSectionWarmer()
        var task: Task<Void, Never>?
        warmer.onWarm = { _ in task?.cancel() }
        task = Task { await run(warmer) }
        await task?.value
        #expect(warmer.warmed == [.storePage], "The read that started finished; no other started")
    }

    @Test func readsNothingWhileTheQuotaIsInItsLastQuarter() async {
        let warmer = FakeSectionWarmer()
        await run(warmer, quota: { AppStoreConnectRateLimit(limit: 3600, remaining: 900) })
        #expect(warmer.warmed.isEmpty)
    }

    @Test func stopsOnceTheQuotaFallsIntoItsLastQuarter() async {
        let warmer = FakeSectionWarmer()
        var remaining = 1000
        warmer.onWarm = { _ in remaining -= 60 }
        await run(warmer, quota: { AppStoreConnectRateLimit(limit: 3600, remaining: remaining) })
        #expect(warmer.warmed == [.storePage, .screenshots])
    }

    /// The minute's limit comes back by itself: it waits and reads the rest.
    @Test func waitsWhileTheMinuteIsInItsLastQuarter() async {
        let waits = Waits()
        let warmer = FakeSectionWarmer()
        var counts = [30, 30, 140].map { AppStoreConnectMinuteCount(limit: 150, remaining: $0) }
        await run(
            warmer, minute: { counts.count > 1 ? counts.removeFirst() : counts.first },
            prefetcher: prefetcher { waits.note($0) }
        )
        #expect(waits.all == [.seconds(1), SectionPrefetcher.minutePause, SectionPrefetcher.minutePause])
        #expect(warmer.warmed.count == AppWorkspaceSection.allCases.count - 1)
    }

    @Test func anUnknownQuotaDoesntStopIt() async {
        let warmer = FakeSectionWarmer()
        await run(warmer, quota: { nil })
        #expect(warmer.warmed.count == AppWorkspaceSection.allCases.count - 1)
    }

    @Test func aSectionAlreadyReadingAheadIsntReadAgain() async {
        let kept = models.models(for: app.id)
        let gate = Gate()
        let running = Task { await kept.warm(.storePage) { await gate.wait() } }
        for _ in 0..<10 {
            await Task.yield()
        }
        let warmer = FakeSectionWarmer()
        await run(warmer)
        #expect(!warmer.warmed.contains(.storePage))
        gate.open()
        await running.value
    }
}
