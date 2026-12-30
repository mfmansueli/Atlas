//
//  PromotedPictureStudioTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Make the Picture…: pictures arrive, the person picks one, and nothing
/// reaches Review & Push by itself.
@MainActor
@Suite("Promoted picture studio")
struct PromotedPictureStudioTests {
    private typealias Data = PromotedTestData
    private let key = PromotedPictureRun.Key(appID: "app1", owner: PromotedTestData.annual)

    private func run(isStartedByAtlas: Bool = true) -> PromotedPictureRun {
        PromotedPictureRun(
            key: key, purchaseName: "Lumen Plus Annual", productID: "lumen.annual", client: "Claude Code", startedAt: Date(timeIntervalSince1970: 0),
            isStartedByAtlas: isStartedByAtlas
        )
    }

    private func picture(_ number: Int) -> PromotedPictureProposal {
        PromotedPictureProposal(file: Data.file("\(number).png"), idea: "Idea \(number)", arrivedAt: Date(timeIntervalSince1970: 0))
    }

    @Test func theLastPictureEndsIt() {
        let studio = PromotedPictureStudio()
        #expect(!studio.add(picture(1), to: key), "Nobody asked")
        studio.begin(run())
        for number in 1...PromotedPictureRun.expectedCount {
            #expect(studio.run(appID: "app1", owner: Data.annual)?.step == .making)
            #expect(studio.add(picture(number), to: key))
        }
        #expect(studio.run(appID: "app1", owner: Data.annual)?.step == .ready)
        studio.add(picture(1), to: key)
        #expect(studio.run(appID: "app1", owner: Data.annual)?.pictures.count == PromotedPictureRun.expectedCount, "The same file once")
    }

    @Test func endingEarlyKeepsWhatArrived() {
        let studio = PromotedPictureStudio()
        studio.begin(run())
        studio.add(picture(1), to: key)
        studio.ended(key)
        #expect(studio.runs[key]?.step == .ready)
        studio.begin(run())
        studio.ended(key)
        #expect(studio.runs[key]?.step == .failed)
        studio.remove(key)
        #expect(studio.runs(for: "app1").isEmpty)
    }

    @Test func aRunSurvivesQuittingAndEndsWithItsSession() {
        let directory = FileManager.default.temporaryDirectory.appending(path: "PromotedRuns-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let studio = PromotedPictureStudio(directory: directory)
        studio.begin(run())
        studio.add(picture(1), to: key)
        #expect(PromotedPictureStudio(directory: directory).runs[key]?.step == .ready, "Atlas's session is gone; its picture isn't")
        studio.begin(run(isStartedByAtlas: false))
        #expect(PromotedPictureStudio(directory: directory).runs[key]?.step == .making, "Pasted elsewhere, it goes on")
    }

    /// App Review rejects a price in it, so the prompt says it four ways.
    @Test func thePromptNeverLetsAPriceIn() {
        let text = PromotedPicturePrompt.text(
            app: "Lumen", appID: "app1", purchase: "Lumen Plus Annual", productID: "lumen.annual", detail: "Everything, for a year"
        )
        #expect(text.contains("Never a price, a currency sign"))
        #expect(text.contains("the word free"))
        #expect(text.contains("propose_promoted_picture"))
        #expect(text.contains("lumen.annual"))
        #expect(text.contains("Nothing is pushed"))
        #expect(!text.contains("$"), "No price of its own either")
    }

    @Test func theSessionMayOnlySendPictures() {
        let purpose = ClaudeCodeRunPurpose.promotedPicture(productID: "lumen.annual")
        #expect(purpose.permissions == .promotedPicture)
        let rules = ClaudeCodePermissions.promotedPicture.allowRules(port: 47321)
        let uploads = rules.filter { $0.hasPrefix("Bash(curl") }
        #expect(!uploads.isEmpty)
        #expect(uploads.allSatisfy { $0.contains("http://127.0.0.1:47321/promoted-picture/") })
        #expect(!rules.contains { $0.hasPrefix("Edit") || $0.hasPrefix("Write") })
    }
}
