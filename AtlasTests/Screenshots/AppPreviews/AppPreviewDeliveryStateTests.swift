//
//  AppPreviewDeliveryStateTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What the Screenshots page says of a live App Preview while Apple is
/// still processing its video, or refused it.
@MainActor
@Suite("App Preview · Apple's processing")
struct AppPreviewDeliveryStateTests {
    private func item(_ state: ScreenshotDeliveryState?, place: ScreenshotsPlace = .onAppStore) throws -> LanguagePageAppPreview {
        let live = LiveAppPreviewSet(
            id: "set", locale: "ja", displayType: .iPhone, previewCount: 1,
            previews: [LiveAppPreview(id: "a", fileName: "a.mov", deliveryState: state)]
        )
        var item = try #require(LanguagePageAppPreviewRow.items(queued: nil, live: live, locale: "ja", displayType: .iPhone).first)
        item.place = place
        return item
    }

    @Test func aProcessedVideoSaysWhereItIs() throws {
        #expect(try item(nil).stateTitle == "On the App Store")
        #expect(try item(ScreenshotDeliveryState(state: "COMPLETE")).stateTitle == "On the App Store")
        #expect(try item(ScreenshotDeliveryState(state: "COMPLETE"), place: .sent).stateTitle == "App Preview · Sent")
    }

    @Test func aVideoBeingProcessedIsntOnTheAppStoreYet() throws {
        let processing = try item(ScreenshotDeliveryState(state: "PROCESSING"))
        #expect(processing.stateTitle == "Apple is processing it")
        #expect(processing.stateText == "Apple is processing it")
        #expect(!processing.isRefused)
    }

    @Test func aRefusedVideoSaysWhyInApplesWords() throws {
        let refused = try item(ScreenshotDeliveryState(state: "FAILED", errors: [
            ScreenshotDeliveryMessage(code: "MOV_RESAVE_STEREO", description: "Your app preview contains unsupported audio."),
        ]))
        #expect(refused.isRefused)
        #expect(refused.stateTitle == "Apple couldn’t process it")
        #expect(refused.live?.refusalDetails == "Your app preview contains unsupported audio.")
        #expect(try item(ScreenshotDeliveryState(state: "FAILED")).live?.refusalDetails == nil)
    }

    // MARK: - What App Store Connect answers

    @Test func thePosterAndTheStateComeFromTheNewerFields() throws {
        let json = """
        {"fileName": "a.mov", "videoUrl": "https://example.com/a.m3u8",
         "previewFrameImage": {"image": {"templateUrl": "https://example.com/new/{w}x{h}.{f}", "width": 886, "height": 1920}},
         "previewImage": {"templateUrl": "https://example.com/old/{w}x{h}.{f}", "width": 443, "height": 960},
         "assetDeliveryState": {"state": "COMPLETE"}, "videoDeliveryState": {"state": "PROCESSING"}}
        """
        let attributes = try JSONDecoder().decode(AppPreviewAttributes.self, from: Data(json.utf8))
        #expect(attributes.posterImage?.width == 886)
        #expect(attributes.deliveryState?.state == "PROCESSING")
    }

    @Test func anAnswerWithOnlyTheOlderFieldsStillReads() throws {
        let json = """
        {"previewImage": {"templateUrl": "https://example.com/old/{w}x{h}.{f}", "width": 443, "height": 960}, "assetDeliveryState": {"state": "COMPLETE"}}
        """
        let attributes = try JSONDecoder().decode(AppPreviewAttributes.self, from: Data(json.utf8))
        #expect(attributes.posterImage?.width == 443)
        #expect(attributes.deliveryState?.isComplete == true)
    }
}
