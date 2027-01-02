//
//  PageTestVersionsToolsTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// `get_page_tests` and `propose_page_test` on the icon, screenshots and
/// App Previews (board 122): what the page and its test have, versions
/// from uploaded files, and using a version or stopping, which wait for
/// the person. No tool reaches App Store Connect.
@MainActor
@Suite("Page test tools · versions")
struct PageTestVersionsToolsTests {
    private typealias Fixtures = PageTestFixtures

    private static let appID = MCPAutopilotFixtures.appID

    @MainActor
    private struct Setup {
        let fixtures = MCPAutopilotFixtures()
        let suggestions = PageTestSuggestionStore()
        let images = ScreenshotHandUploads()
        let services: FakePageTestServices

        var getTool: GetPageTestsTool {
            var tool = GetPageTestsTool()
            tool.provider = { _ in FakePageTestsProvider() }
            tool.pageProvider = { [services] _ in services }
            tool.suggestions = suggestions
            return tool
        }

        var proposeTool: ProposePageTestTool {
            var tool = ProposePageTestTool()
            tool.provider = { _ in FakePageTestsProvider() }
            tool.pageProvider = { [services] _ in services }
            tool.suggestions = suggestions
            tool.images = images
            tool.videos = AppPreviewUploads(token: "t")
            tool.now = { Fixtures.today }
            return tool
        }

        var suggestion: PageTestSuggestion? { suggestions.suggestion(for: PageTestVersionsToolsTests.appID) }

        /// Uploads a screenshot as the assistant does; its file ID.
        func upload(size: PixelSize = ScreenshotTextTestImage.size) throws -> String {
            let image = try #require(ScreenshotTextTestImage.png(["Your week"]))
            let file = try ScreenshotHandFilesFolder.shared.save(image, fileName: "01.png", pixelSize: size, appID: PageTestVersionsToolsTests.appID)
            images.add(ScreenshotHandUploads.Upload(appID: PageTestVersionsToolsTests.appID, file: file, hasTransparency: false))
            return file.id
        }

        func propose(_ arguments: [String: JSONValue]) async throws -> MCPToolOutcome {
            try await fixtures.call(proposeTool, arguments)
        }
    }

    private func setup(_ test: PageTestAtApple? = nil) -> Setup {
        Setup(services: FakePageTestServices(Fixtures.snapshot(test)))
    }

    private func arguments(_ versions: [JSONValue], _ extra: [String: JSONValue] = [:]) -> [String: JSONValue] {
        var arguments: [String: JSONValue] = ["versions": .array(versions), "reason": "Warm covers get more taps in your events."]
        arguments.merge(extra) { _, new in new }
        return arguments
    }

    private func suggestion(from client: String) -> PageTestSuggestion {
        PageTestSuggestion(id: "pts-other", action: .stop(testID: "exp-1"), client: client, why: "Apple shows it doing worse.")
    }

    // MARK: - get_page_tests

    @Test func theTestsVersionsAndTheIconsThePageCanShow() async throws {
        let setup = setup(Fixtures.running())
        let page = try #require(try await setup.fixtures.call(setup.getTool).result["page"])
        #expect(page["testIcons"]?.arrayValue?.compactMap(\.stringValue) == ["AppIcon-Warm", "AppIcon-Night"])
        #expect(page["buildNumber"] == "204")
        #expect(page["versionInPreparation"] == "1.4")
        #expect(page["suggestion"] == .null)
        let versions = try #require(page["test"]?["versions"]?.arrayValue)
        #expect(versions.compactMap { $0["versionId"]?.stringValue } == ["tr-1", "tr-2"])
        #expect(versions[1]["iconName"] == "AppIcon-Warm")
        #expect(versions[1]["screenshots"] == 5)
        #expect(versions[1]["appPreviews"] == 0)
    }

    // MARK: - A test with versions

    @Test func versionsWaitOnThePageWithTheirFiles() async throws {
        let setup = setup()
        let fileID = try setup.upload()
        let outcome = try await setup.propose(arguments([
            ["screenshots": [["device": "iphone", "fileIds": [.string(fileID)]]]],
            ["icon": "AppIcon-Warm", "screenshots": [["device": "iphone", "locale": "de-DE", "fileIds": [.string(fileID)]]]],
        ], ["name": "Warm colors", "trafficProportion": 30]))
        #expect(outcome.result["status"] == "queued")
        #expect(outcome.result["notes"] == nil)

        let suggestion = try #require(setup.suggestion)
        let draft = try #require(suggestion.draft)
        #expect(suggestion.client == AutopilotTestFixtures.client)
        #expect(draft.name == "Warm colors")
        #expect(draft.trafficProportion == 30)
        #expect(draft.versions.map(\.news.caption) == ["New screenshots", "New screenshots and icon"])
        #expect(draft.versions[0].sets.first?.locale == nil)
        #expect(draft.versions[1].sets.first?.locale == "de-DE")
        #expect(draft.filePaths.allSatisfy { FileManager.default.fileExists(atPath: $0) })
        #expect(setup.images.upload(id: fileID, appID: Self.appID) == nil, "The upload was taken")
        #expect(setup.services.fake.log.isEmpty, "Nothing goes to App Store Connect")
        #expect(setup.services.drafts.draft(for: Self.appID).isEmpty, "The person's own draft stays as it is")
        setup.services.files.prune(appID: Self.appID, keeping: [])
    }

    @Test func anIconTheBuildDoesntHaveIsQueuedWithWhatItNeeds() async throws {
        let setup = setup()
        let outcome = try await setup.propose(arguments([["icon": "AppIcon-Sunrise"]]))
        #expect(outcome.result["status"] == "queued")
        let note = try #require(outcome.result["notes"]?.arrayValue?.first?.stringValue)
        #expect(note.contains("Version A’s icon “AppIcon-Sunrise” isn’t in build 204"))
    }

    @Test(arguments: [
        ([JSONValue](), "send 1 to 3"),
        ([[:]], "versions[0] changes nothing"),
        ([["screenshots": [["device": "iphone", "fileIds": ["nope"]]]]], "not every fileId is an upload"),
        ([["screenshots": [["device": "iphone", "locale": "fr-FR", "fileIds": ["nope"]]]]], "isn’t one of the page’s languages"),
        ([["appPreviews": [["device": "ipad", "fileIds": ["nope"]]]]], "appPreviewUploadURL"),
    ] as [([JSONValue], String)])
    func versionsThatCantGoAreRefusedWithWhy(versions: [JSONValue], reason: String) async throws {
        let setup = setup()
        let outcome = try await setup.propose(arguments(versions))
        #expect(outcome.result["status"] == "refused")
        #expect(outcome.result["reason"]?.stringValue?.contains(reason) == true)
        #expect(setup.suggestion == nil)
    }

    @Test func aTestInTheWayOrNoReasonRefusesIt() async throws {
        let running = try await setup(Fixtures.running()).propose(arguments([["icon": "AppIcon-Warm"]]))
        #expect(running.result["code"] == "test_in_progress")
        let silent = try await setup().propose(["versions": [["icon": "AppIcon-Warm"]]])
        #expect(silent.result["code"] == "no_reason")
    }

    @Test func versionsAndPlacementAreTwoDifferentTests() async {
        await #expect(throws: MCPToolError.self) {
            _ = try await setup().propose(arguments([["icon": "AppIcon-Warm"]], ["placement": "header"]))
        }
    }

    // MARK: - A running test

    @Test func usingAVersionAndStoppingWaitForThePerson() async throws {
        let setup = setup(Fixtures.running())
        let use = try await setup.propose([
            "action": "useVersion", "testId": "exp-1", "versionId": "tr-2", "reason": "You said Apple shows it performing better.",
        ])
        #expect(use.result["status"] == "queued")
        #expect(setup.suggestion?.action == .use(testID: "exp-1", versionID: "tr-2", title: "Version B"))

        let stop = try await setup.propose(["action": "stop", "testId": "exp-1", "reason": "You said Apple shows both doing worse."])
        #expect(stop.result["replaced"]?.stringValue == use.result["proposalId"]?.stringValue)
        #expect(setup.suggestion?.action == .stop(testID: "exp-1"))
        #expect(setup.services.fake.log.isEmpty, "Nothing is used or stopped")
    }

    @Test func onlyARunningTestsOwnVersionCanBeUsed() async throws {
        let setup = setup(Fixtures.running())
        let version = try await setup.propose(["action": "useVersion", "testId": "exp-1", "versionId": "tr-9", "reason": "It did better."])
        #expect(version.result["code"] == "unknown_version")
        let test = try await setup.propose(["action": "stop", "testId": "exp-9", "reason": "It did worse."])
        #expect(test.result["code"] == "unknown_test")
        let waiting = try await self.setup(Fixtures.running(state: "IN_REVIEW")).propose(["action": "stop", "testId": "exp-1", "reason": "It did worse."])
        #expect(waiting.result["code"] == "not_running")
    }

    // MARK: - Taking it back

    @Test func anAssistantTakesBackItsOwnOnly() async throws {
        let setup = setup(Fixtures.running())
        setup.suggestions.put(suggestion(from: "Another assistant"), for: Self.appID)
        let other = try await setup.propose(["action": "withdraw", "proposalId": "pts-other"])
        #expect(other.result["code"] == "not_yours")
        #expect(setup.suggestion != nil)

        setup.suggestions.put(suggestion(from: AutopilotTestFixtures.client), for: Self.appID)
        let mine = try await setup.propose(["action": "withdraw", "proposalId": "pts-other"])
        #expect(mine.result["status"] == "withdrawn")
        #expect(setup.suggestion == nil)
    }

    @Test func listProposalsHasTheOneThatWaits() async throws {
        let setup = setup(Fixtures.running())
        setup.suggestions.put(suggestion(from: "Claude Code"), for: Self.appID)
        var tool = ListProposalsTool()
        tool.pageTestSuggestions = setup.suggestions
        let result = try await setup.fixtures.call(tool).result
        #expect(result["pageTestSuggestion"]?["proposalId"] == "pts-other")
        #expect(result["pageTestSuggestion"]?["action"] == "stop")
    }
}
#endif
