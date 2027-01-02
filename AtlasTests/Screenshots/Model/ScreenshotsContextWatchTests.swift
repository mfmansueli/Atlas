//
//  ScreenshotsContextWatchTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// The screenshots context learns from App Store Connect whether the
/// version's build has an Apple Watch app.
@MainActor
@Suite("ScreenshotsContext · Apple Watch app")
struct ScreenshotsContextWatchTests {
    private struct Failure: Error {}

    private static var context: ScreenshotsContext {
        ScreenshotsContext(primaryLocale: .englishUS, version: ScreenshotsTestFixtures.editableVersion)
    }

    @Test func theVersionsBuildIsAsked() async {
        var context = Self.context
        var asked: [String] = []
        await context.readWatchApp { id in
            asked.append(id)
            return true
        }
        #expect(asked == ["v14"])
        #expect(context.hasWatchApp)
    }

    @Test func aFailureLeavesTheWatchOut() async {
        var context = Self.context
        context.hasWatchApp = true
        await context.readWatchApp { _ in throw Failure() }
        #expect(!context.hasWatchApp)
    }

    // MARK: - Only for Apple Watch

    @Test func aBuildWithAWatchAppIsAskedWhetherItHasMore() async {
        var context = Self.context
        context.hasWatchApp = true
        await context.readWatchOnly { $0 == "v14" }
        #expect(context.isWatchOnly)
        #expect(context.family == .watch)
    }

    @Test func aFailureLeavesItAnIPhoneApp() async {
        var context = Self.context
        context.hasWatchApp = true
        context.isWatchOnly = true
        await context.readWatchOnly { _ in throw Failure() }
        #expect(!context.isWatchOnly)
        #expect(context.family == .iOS)
    }

    @Test func aBuildWithoutAWatchAppIsntAsked() async {
        var context = Self.context
        await context.readWatchOnly { _ in
            Issue.record("Nothing to ask")
            return true
        }
        #expect(!context.isWatchOnly)
    }

    @Test func aVersionWithoutAnIDAsksNothing() async {
        var context = ScreenshotsContext(
            primaryLocale: .englishUS,
            version: ScreenshotsVersion(id: nil, versionString: "1.0", stateTitle: "Prepare for Submission", isEditable: true)
        )
        await context.readWatchApp { _ in
            Issue.record("Nothing to ask")
            return true
        }
        #expect(!context.hasWatchApp)
    }
}
