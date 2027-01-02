//
//  PageTestRunTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Making a page test at Apple from the draft: the calls in order, what a
/// failure halfway leaves (nothing), and a test that starts by itself.
/// App Store Connect is a fake.
@MainActor
@Suite("Page test · making it")
struct PageTestRunTests {
    private typealias Fixtures = PageTestFixtures

    private let failure = AppStoreConnectError.server(statusCode: 500, detail: nil)
    private let iconOnly = PageTestDraft(name: "Warm colors", versions: [PageTestVersionDraft(icon: PageTestIcon(name: "AppIcon-Warm"))])

    private func run(_ fake: FakePageTestRequests, transport: FakePageScreenshotsTransport = FakePageScreenshotsTransport()) -> PageTestRun {
        PageTestRun(
            requests: fake, transport: transport, calls: PageTestCalls(sleep: { _ in }), pollInterval: .zero,
            readFile: { path in
                guard !path.hasSuffix("gone.png") else { throw CocoaError(.fileNoSuchFile) }
                return Data(path.utf8)
            }
        )
    }

    private func problem(_ outcome: PageTestOutcome) throws -> AppleErrorCopy {
        guard case let .failed(copy) = outcome else {
            Issue.record("\(outcome) isn't a failure")
            throw CancellationError()
        }
        return copy
    }

    // MARK: - Made

    @Test func everyVersionGetsItsIconAndEveryLanguage() async {
        let fake = FakePageTestRequests()
        var draft = iconOnly
        draft.versions.append(PageTestVersionDraft(icon: PageTestIcon(name: "AppIcon-Night")))
        let outcome = await run(fake).make(draft, for: Fixtures.app, languages: ["en-US", "de-DE"])
        #expect(outcome == .needsReview(testID: "exp-new"))
        #expect(fake.log == [
            "tests", "create Warm colors 50",
            "version Version A AppIcon-Warm", "language tr-1 en-US", "language tr-1 de-DE",
            "version Version B AppIcon-Night", "language tr-2 en-US", "language tr-2 de-DE",
            "tests",
        ])
    }

    /// The same upload as a custom product page's, on the version's page.
    @Test func screenshotsGoOnTheVersionsPage() async {
        let transport = FakePageScreenshotsTransport()
        let draft = PageTestDraft(name: "Calm", versions: [PageTestVersionDraft(sets: [Fixtures.screenshots(files: ["1.png", "2.png"])])])
        let outcome = await run(FakePageTestRequests(), transport: transport).make(draft, for: Fixtures.app, languages: ["en-US"])
        #expect(outcome.isMade)
        #expect(transport.log == [
            "sets tr-1-en-US APP_IPHONE_67", "create set tr-1-en-US APP_IPHONE_67",
            "reserve 1.png set-new", "upload shot-1 0", "commit shot-1",
            "reserve 2.png set-new", "upload shot-2 0", "commit shot-2",
            "status shot-1", "status shot-2",
            "reorder set-new shot-1 shot-2",
        ])
    }

    @Test func aTestAppleDoesntReviewStarts() async {
        let fake = FakePageTestRequests(reviewRequired: false)
        let outcome = await run(fake).make(iconOnly, for: Fixtures.app, languages: ["en-US"])
        #expect(outcome == .started(testID: "exp-new"))
        #expect(fake.log.last == "start exp-new")
    }

    @Test func aTestThatDidntStartIsStillThere() async {
        let fake = FakePageTestRequests(reviewRequired: false, failures: ["start": failure])
        let outcome = await run(fake).make(iconOnly, for: Fixtures.app, languages: ["en-US"])
        #expect(outcome.isMade)
        #expect(outcome.problem?.summary.hasPrefix("The test is made but didn’t start.") == true)
        #expect(!fake.log.contains { $0.hasPrefix("delete") })
    }

    // MARK: - Not made

    @Test func anotherTestInTheWayStopsItBeforeAnything() async {
        let fake = FakePageTestRequests(tests: [Fixtures.running().experiment])
        let outcome = await run(fake).make(iconOnly, for: Fixtures.app, languages: ["en-US"])
        #expect(outcome == .inProgress(name: "Warm colors", state: "running"))
        #expect(outcome.problem?.summary == "“Warm colors” is already at Apple, running. Apple allows one test at a time.")
        #expect(fake.log == ["tests"])
    }

    @Test func aTestTheListDidntShowIsInTheWayToo() async {
        let fake = FakePageTestRequests(failures: ["create": .rejected(statusCode: 409, code: "STATE_ERROR", detail: nil)])
        let outcome = await run(fake).make(iconOnly, for: Fixtures.app, languages: ["en-US"])
        #expect(outcome == .inProgress(name: nil, state: "in progress"))
    }

    @Test func aFailedVersionTakesTheDraftBack() async throws {
        let fake = FakePageTestRequests(failures: ["version Version B": failure])
        let copy = try await problem(run(fake).make(Fixtures.draft(), for: Fixtures.app, languages: ["en-US"]))
        #expect(copy.summary.hasPrefix("Version B wasn’t made."))
        #expect(copy.summary.hasSuffix("The unfinished draft was deleted."))
        #expect(fake.log.last == "delete exp-new")
        #expect(fake.tests.isEmpty)
    }

    @Test func aFailedLanguageIsNamed() async throws {
        let fake = FakePageTestRequests(failures: ["language tr-1 de-DE": failure])
        let copy = try await problem(run(fake).make(iconOnly, for: Fixtures.app, languages: ["en-US", "de-DE", "ja"]))
        #expect(copy.summary.hasPrefix("Version A wasn’t sent in \(PageTestRun.languageName("de-DE"))."))
        #expect(!fake.log.contains("language tr-1 ja"))
    }

    @Test func aDraftThatCouldntBeDeletedIsSaid() async throws {
        let fake = FakePageTestRequests(failures: ["version": failure, "delete": failure])
        let copy = try await problem(run(fake).make(iconOnly, for: Fixtures.app, languages: ["en-US"]))
        #expect(copy.summary.hasSuffix("Delete the unfinished draft “Warm colors” in App Store Connect before a new test."))
    }

    @Test func aFileThatIsGoneSaysWhichAndWhere() async throws {
        let draft = PageTestDraft(name: "Calm", versions: [PageTestVersionDraft(sets: [Fixtures.screenshots(files: ["gone.png"])])])
        let fake = FakePageTestRequests()
        let copy = try await problem(run(fake).make(draft, for: Fixtures.app, languages: ["en-US"]))
        #expect(copy.summary.hasPrefix("“gone.png” isn’t on this Mac anymore. Choose it again in Version A."))
        #expect(fake.log.last == "delete exp-new")
    }

    @Test func stoppingItDeletesWhatWasMade() async {
        let fake = FakePageTestRequests()
        let run = run(fake)
        fake.onCall { line in
            if line == "language tr-1 en-US" { run.cancel() }
        }
        let outcome = await withCheckedContinuation { continuation in
            run.start(iconOnly, for: Fixtures.app, languages: ["en-US", "de-DE"]) { continuation.resume(returning: $0) }
        }
        #expect(outcome == .cancelled("You stopped it. The unfinished draft was deleted."))
        #expect(fake.log.last == "delete exp-new")
        #expect(!run.isRunning)
    }
}
