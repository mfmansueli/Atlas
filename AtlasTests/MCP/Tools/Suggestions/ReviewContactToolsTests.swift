//
//  ReviewContactToolsTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The person's contact and files for App Review in the tools' answers: the
/// contact only when it's asked for, the files never.
@MainActor
@Suite("MCP · the review contact and files stay private")
struct ReviewContactToolsTests {
    private let changes = ChangeQueue()
    private let lumen = StoreApp(id: DebugFixtures.AppID.lumen, name: "Lumen", bundleID: "dev.example.info", sku: nil, primaryLocale: "en-US")
    private let phone = "+39 011 555 0142"

    private func call(_ tool: some MCPTool, _ arguments: [String: JSONValue] = [:]) async throws -> MCPToolOutcome {
        var arguments = arguments
        arguments["appId"] = .string(lumen.id)
        let workspace = MCPTestFixtures.workspace(apps: [lumen], changes: changes, appInformation: SampleAppInformationServices())
        return try await tool.call(MCPToolArguments(arguments), in: MCPToolContext(workspace: workspace, clientName: "Claude Code"))
    }

    private var builder: AppInformationChangeBuilder {
        AppInformationChangeBuilder(appID: lumen.id, ids: SampleAppInformationContent.lumen(versionID: nil).ids, versionString: "1.4")
    }

    @Test func getAppInformationLeavesTheContactOutUnlessAsked() async throws {
        let plain = try await call(GetAppInformationTool()).result.jsonString()
        #expect(!plain.contains(phone))
        #expect(!plain.contains("review@northpier.dev"))
        let asked = try await call(GetAppInformationTool(), ["include": ["reviewContact"]]).result.jsonString()
        #expect(asked.contains(phone))
        #expect(asked.contains("review@northpier.dev"))
    }

    @Test func anUnknownIncludeIsRefused() async {
        await #expect(throws: MCPToolError.self) { try await call(GetAppInformationTool(), ["include": ["password"]]) }
    }

    @Test func aQueuedContactShowsThatItChangesNotWhatItSays() async throws {
        let saved = SampleAppInformationContent.review
        var edited = saved
        edited.phone = "+39 011 555 0199"
        try changes.upsert(#require(builder.reviewFieldChange(.phone, from: saved, to: edited)))
        let queued = try await call(GetQueuedChangesTool()).result
        #expect(queued["count"] == 1)
        #expect(!queued.jsonString().contains("555 01"))
    }

    @Test func aFileForTheReviewerShowsWithoutItsName() async throws {
        let file = ChosenReviewerFile(id: "F1", fileName: "NDA with Mingyu.pdf", fileSize: 1000, checksum: "abc", path: "/tmp/F1.pdf")
        try changes.upsert(#require(builder.addedFileChange(file)))
        changes.upsert(builder.removedFileChange(ReviewerFile(id: "a1", fileName: "Contract.pdf")))
        let queued = try await call(GetQueuedChangesTool()).result
        #expect(queued["count"] == 2)
        #expect(!queued.jsonString().contains("Mingyu"))
        #expect(!queued.jsonString().contains("Contract"))
        let rows = try #require(queued["changes"]?.arrayValue)
        #expect(rows.allSatisfy { $0["hidden"] == .string(MCPReviewerFiles.hiddenNote) })
    }

    @Test func getComplianceKeepsThePhoneAndEmailToThePerson() async throws {
        let plain = try await call(GetComplianceTool()).result
        #expect(plain["preparedTraderDetails"]?["name"] == "Northpier Studio")
        #expect(plain["preparedTraderDetails"]?["phone"] == nil)
        #expect(plain["preparedTraderDetails"]?["email"] == nil)
    }
}
#endif
