//
//  ScreenshotDevicesToolsTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// Which devices the screenshot tools offer an assistant: the app's, Mac
/// once it may take it, and a refusal that names them for any other.
@MainActor
@Suite("MCP · the devices an app's screenshots are for")
struct ScreenshotDevicesToolsTests {
    private static func workspace(_ platforms: [String], document: ScreenshotsDocument = ScreenshotsSampleDocuments.standard) -> MCPWorkspace {
        FamilyPlanFixtures.workspace(MCPScreenshotsFixtures.workspace(document).0, platforms: platforms)
    }

    private static func context(_ platforms: [String], _ arguments: [String: JSONValue] = [:]) async throws -> MCPToolOutcome {
        try await MCPScreenshotsFixtures.call(GetScreenshotContextTool(), arguments, in: workspace(platforms))
    }

    private static func names(_ json: JSONValue?) -> [String] {
        (json?.arrayValue ?? []).compactMap { $0.stringValue ?? $0["displayType"]?.stringValue }
    }

    // MARK: - get_screenshot_context

    @Test(arguments: [
        (["IOS"], ["iphone", "iphone_duo", "ipad"]), (["IOS", "MAC_OS"], ["iphone", "iphone_duo", "ipad", "mac"]),
        (["MAC_OS"], ["mac"]), (["VISION_OS"], ["vision"]), (["MAC_OS", "VISION_OS"], ["mac", "vision"]),
    ])
    func itListsTheAppsDevices(platforms: [String], devices: [String]) async throws {
        let result = try await Self.context(platforms).result
        #expect(Self.names(result["devices"]) == devices)
    }

    /// An App Preview is recorded on iPhone and iPad only.
    @Test func onlyAnIPhoneAppGetsTheAppPreviewUpload() async throws {
        #expect(try await Self.context(["IOS"]).result["appPreviewUploadURL"] != nil)
        #expect(try await Self.context(["MAC_OS"]).result["appPreviewUploadURL"] == nil)
    }

    @Test func aDeviceTheAppCantHaveIsRefusedNamingItsOwn() async throws {
        let outcome = try await Self.context(["IOS"], ["locale": "en-US", "displayType": "mac"])
        #expect(outcome.result["status"] == "refused")
        let reason = try #require(outcome.result["reason"]?.stringValue)
        #expect(reason.contains("isn’t on Mac"))
        #expect(reason.contains(["iphone", "iphone_duo", "ipad"].formatted(.list(type: .or))))
        let vision = try await Self.context(["VISION_OS"], ["locale": "en-US", "displayType": "iphone"])
        #expect(vision.result["reason"]?.stringValue?.hasSuffix("Its screenshots can be for vision.") == true)
    }

    // MARK: - The devices

    /// App Store Connect couldn't be read: nothing is turned away, and no
    /// list is given as if it had been.
    @Test func withoutTheVersionsNothingIsRefused() async {
        var storePage = SampleStorePageServices()
        storePage.error = .unexpectedPayload
        let workspace = MCPTestFixtures.workspace(storePage: storePage)
        let devices = await MCPScreenshotDevices.load(for: AutopilotTestFixtures.app, document: nil, in: workspace)
        #expect(devices.context == nil)
        #expect(devices.family == .iOS)
        #expect(await devices.listed() == nil)
        for display in ScreenshotDisplayType.studio {
            #expect(await devices.refusal(for: display) == nil)
        }
    }

    /// A watch app may be in a build that wasn't sent yet.
    @Test func anIPhoneAppsAppleWatchIsNeverTurnedAway() async {
        let devices = await MCPScreenshotDevices.load(
            for: AutopilotTestFixtures.app, document: nil, in: Self.workspace(["IOS"])
        )
        #expect(devices.mayTake(.watch))
        #expect(!devices.mayTake(.mac))
        #expect(!devices.mayTake(.visionPro))
    }

    /// An iPad app made for Mac has no macOS version; its Mac captures say
    /// it's there.
    @Test func macStaysOnceItHasCaptures() async {
        var document = SampleEveryDevice.document
        SampleEveryDevice.addMac(to: &document)
        let devices = await MCPScreenshotDevices.load(for: AutopilotTestFixtures.app, document: document, in: Self.workspace(["IOS"]))
        #expect(devices.mayTake(.mac))
        #expect(devices.drawn == [.iPhone, .iPhoneDuo, .iPad, .mac])
    }

    // MARK: - The tools that draw

    @Test func theToolsDrawOnTheAppsDevice() async throws {
        let mac = await MCPScreenshotDevices.load(
            for: AutopilotTestFixtures.app, document: ScreenshotsSampleDocuments.standard, in: Self.workspace(["MAC_OS"])
        )
        #expect(try mac.drawnDisplay(nil) == .mac)
        #expect(mac.captioned == [.mac])
        #expect(throws: MCPToolError.invalidArgument(name: "displayType", expected: "“mac”")) { try mac.drawnDisplay("iphone") }
        let vision = await MCPScreenshotDevices.load(
            for: AutopilotTestFixtures.app, document: ScreenshotsSampleDocuments.standard, in: Self.workspace(["VISION_OS"])
        )
        #expect(try vision.drawnDisplay(nil) == .visionPro)
        #expect(vision.captioned == [.visionPro])
    }
}
#endif
