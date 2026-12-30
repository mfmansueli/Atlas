//
//  PromotedPictureNewsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the menu bar knows of Make the Picture…: at work, then news until
/// the person sees it on the Promoted page.
@MainActor
@Suite("Promoted picture news")
struct PromotedPictureNewsTests {
    private typealias Data = PromotedTestData
    private let key = PromotedPictureRun.Key(appID: "app1", owner: PromotedTestData.annual)
    private let start = Date(timeIntervalSince1970: 0)

    private func run(isStartedByAtlas: Bool = true) -> PromotedPictureRun {
        PromotedPictureRun(
            key: key, purchaseName: "Lumen Plus Annual", productID: "lumen.annual", client: "Claude Code", startedAt: start,
            isStartedByAtlas: isStartedByAtlas
        )
    }

    private func add(_ count: Int, to studio: PromotedPictureStudio) {
        for number in 1...count {
            studio.add(PromotedPictureProposal(file: Data.file("\(number).png"), idea: "Idea \(number)", arrivedAt: start), to: key)
        }
    }

    private func session(_ phase: ClaudeCodeRun.Phase) -> ClaudeCodeRun {
        ClaudeCodeRun(
            id: UUID(), appID: "app1", appName: "Lumen", purpose: .promotedPicture(productID: "lumen.annual"), prompt: "", workingDirectory: "/",
            startedAt: start, phase: phase
        )
    }

    @Test func readyPicturesAreNewsUntilThePageShows() {
        let studio = PromotedPictureStudio()
        var told: [PromotedPictureRun] = []
        studio.onReady = { told.append($0) }
        studio.begin(run())
        #expect(studio.newsRuns(for: "app1").isEmpty)
        add(PromotedPictureRun.expectedCount, to: studio)
        #expect(studio.newsRuns(for: "app1").map(\.key) == [key])
        #expect(studio.newsRuns(for: "app2").isEmpty)
        #expect(told.count == 1)
        studio.watch("app1")
        studio.stopWatching("app1")
        #expect(studio.newsRuns(for: "app1").isEmpty, "Seen stays seen")
    }

    @Test func onThePageNothingIsNews() {
        let studio = PromotedPictureStudio()
        var told = 0
        studio.onReady = { _ in told += 1 }
        studio.watch("app1")
        studio.begin(run())
        add(PromotedPictureRun.expectedCount, to: studio)
        #expect(told == 0)
        // Another app's page took its place before this one left.
        studio.watch("app2")
        studio.stopWatching("app1")
        #expect(studio.watchedAppID == "app2")
        #expect(studio.newsRuns(for: "app1").isEmpty)
    }

    /// Closing the window keeps its page, but nobody sees it.
    @Test func aClosedWindowsPageSeesNothingUntilItComesBack() {
        let studio = PromotedPictureStudio()
        let window = TestSwitch(true)
        studio.isWindowShown = { window.isOn }
        studio.watch("app1")
        studio.begin(run())
        window.isOn = false
        add(PromotedPictureRun.expectedCount, to: studio)
        #expect(studio.newsRuns(for: "app1").count == 1)
        window.isOn = true
        studio.watch("app1")
        #expect(studio.newsRuns(for: "app1").isEmpty)
        #expect(studio.runs[key]?.seenStep == .ready)
    }

    @Test func aFailureIsNewsAndTheNextRunStartsOver() {
        let studio = PromotedPictureStudio()
        studio.begin(run())
        studio.claudeRunEnded(session(.finished))
        #expect(studio.newsRuns(for: "app1").map(\.step) == [.failed])
        studio.watch("app1")
        studio.stopWatching("app1")
        studio.begin(run())
        studio.claudeRunEnded(session(.finished))
        #expect(studio.newsRuns(for: "app1").count == 1)
    }

    /// The person's own Stop is no failure; what arrived before it stays.
    @Test func stoppingTheSessionIsntAFailure() {
        let studio = PromotedPictureStudio()
        studio.begin(run())
        studio.claudeRunEnded(session(.stopped))
        #expect(studio.runs.isEmpty)
        studio.begin(run())
        add(1, to: studio)
        studio.claudeRunEnded(session(.stopped))
        #expect(studio.runs[key]?.step == .ready)
    }

    /// Nothing tells Atlas that a prompt pasted elsewhere was given up.
    @Test func aPastedPromptStopsCountingOnceItsQuiet() {
        let studio = PromotedPictureStudio()
        let later = start.addingTimeInterval(PromotedPictureRun.quietLimit + 1)
        studio.begin(run(isStartedByAtlas: false))
        #expect(studio.workingRuns(at: start).count == 1)
        #expect(studio.workingRuns(at: later).isEmpty)
        studio.begin(run())
        #expect(studio.workingRuns(at: later).count == 1, "Atlas knows when its own session ends")
    }

    @Test func whatWasSeenSurvivesQuitting() {
        let directory = FileManager.default.temporaryDirectory.appending(path: "PromotedNews-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let studio = PromotedPictureStudio(directory: directory)
        studio.begin(run())
        add(PromotedPictureRun.expectedCount, to: studio)
        #expect(PromotedPictureStudio(directory: directory).newsRuns(for: "app1").count == 1)
        studio.watch("app1")
        #expect(PromotedPictureStudio(directory: directory).newsRuns(for: "app1").isEmpty)
    }
}
