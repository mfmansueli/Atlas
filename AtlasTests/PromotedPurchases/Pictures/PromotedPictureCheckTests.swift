//
//  PromotedPictureCheckTests.swift
//  AtlasTests
//

import CoreGraphics
import Foundation
import Testing
@testable import Atlas

/// What Apple takes as the picture, checked when it's chosen.
@Suite("Promoted picture check")
struct PromotedPictureCheckTests {
    private func problem(_ data: Data, fileName: String = "a.png") -> PromotedPictureProblem? {
        do {
            _ = try PromotedPictureCheck.checked(data, fileName: fileName)
            return nil
        } catch {
            return error as? PromotedPictureProblem
        }
    }

    @Test func aFullSquarePasses() throws {
        let checked = try PromotedPictureCheck.checked(PromotedTestData.png(), fileName: "a.png")
        #expect(checked.isPNG)
        let image = try #require(ScreenshotPNG.image(checked.data))
        #expect([.none, .noneSkipLast, .noneSkipFirst].contains(image.alphaInfo), "The empty alpha channel is left out")
        #expect(problem(EventArtworkTestFiles.jpeg(width: 1024, height: 1024), fileName: "a.jpg") == nil)
    }

    @Test func anotherSizeIsRefusedWithItsSize() {
        #expect(problem(PromotedTestData.png(side: 512)) == .wrongSize(PixelSize(width: 512, height: 512)))
        #expect(PromotedPictureProblem.wrongSize(PixelSize(width: 512, height: 512)).localizedDescription.contains("512 × 512"))
    }

    @Test func transparencyAndRoundedCornersAreRefused() {
        #expect(problem(PromotedTestData.png(corner: 230)) == .transparency)
        #expect(problem(PromotedTestData.png(corner: 230, cornersAreClear: false)) == .roundedCorners)
    }

    @Test func somethingElseIsntAPicture() {
        #expect(problem(Data("hello".utf8), fileName: "notes.txt") == .notAnImage(fileName: "notes.txt"))
    }

    @Test func theFolderKeepsItUnderItsOwnName() throws {
        let folder = PromotedTestData.folder()
        let file = try folder.save(PromotedTestData.png(), fileName: "Annual.jpeg", appID: "app1")
        #expect(file.fileName == "Annual.png", "The name says what the bytes are")
        #expect(folder.file(id: file.id, appID: "app1") != nil)
        #expect(folder.file(id: file.id, appID: "app2") == nil)
        #expect(folder.file(id: "../\(file.id)", appID: "app1") == nil)
    }

    @Test func aPriceInItIsRefusedOrWarnedAbout() {
        let findings = PromotedPictureTextCheck.findings(in: ["Only $39.99"], appName: "Lumen")
        #expect(PromotedPictureTextCheck.refusal(for: findings)?.contains("2.3.7") == true)
        #expect(PromotedPictureTextCheck.warning(for: findings) != nil)
        #expect(PromotedPictureTextCheck.refusal(for: PromotedPictureTextCheck.findings(in: ["Free for a week"], appName: "Lumen")) != nil)
        #expect(PromotedPictureTextCheck.refusal(for: PromotedPictureTextCheck.findings(in: [], appName: "Lumen")) == nil)
    }
}
