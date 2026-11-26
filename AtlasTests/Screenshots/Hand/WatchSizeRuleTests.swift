//
//  WatchSizeRuleTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Apple Watch screenshots must be one size in every language (board 94).
@Suite("WatchSizeRule")
struct WatchSizeRuleTests {
    private let ultra = PixelSize(width: 422, height: 514)
    private let series10 = PixelSize(width: 416, height: 496)

    @Test func anySizeFitsWhenNoLanguageHasOne() {
        #expect(WatchSizeRule.check(series10, inUse: .none) == .fits)
    }

    @Test func theOtherLanguagesSizeFits() {
        let inUse = WatchSizeRule.InUse(otherLanguages: [ultra, ultra])
        #expect(WatchSizeRule.check(ultra, inUse: inUse) == .fits)
    }

    @Test func anotherSizeThanTheOtherLanguagesIsRefused() {
        let inUse = WatchSizeRule.InUse(otherLanguages: [ultra], thisLanguage: [series10])
        #expect(WatchSizeRule.check(series10, inUse: inUse) == .mismatch(uses: ultra, inOtherLanguages: true))
    }

    @Test func withoutOtherLanguagesThisLanguagesSizeCounts() {
        let inUse = WatchSizeRule.InUse(thisLanguage: [ultra])
        #expect(WatchSizeRule.check(series10, inUse: inUse) == .mismatch(uses: ultra, inOtherLanguages: false))
        #expect(WatchSizeRule.check(ultra, inUse: inUse) == .fits)
    }

    @Test func theMostCommonSizeIsTheOneInUse() {
        #expect(WatchSizeRule.sizeInUse([series10, ultra, ultra]) == ultra)
        #expect(WatchSizeRule.sizeInUse([series10, ultra]) == series10)
        #expect(WatchSizeRule.sizeInUse([]) == nil)
    }

    @Test func theProblemSaysTheSizeAndWhy() {
        let text = WatchSizeRule.problem(uses: ultra, inOtherLanguages: true)
        #expect(text == "Apple Watch screenshots must be the same size in every language. The other languages use 422 × 514.")
    }

    #if DEBUG
    @Test func aWatchFileOfAnotherSizeIsRefusedByTheCheck() {
        let file = ScreenshotHandTestFiles.chosen("Series 10.png", size: series10)
        let check = ScreenshotHandFileCheck(file, device: .watch, watch: WatchSizeRule.InUse(otherLanguages: [ultra]))
        #expect(check == .otherWatchSize(series10, uses: ultra, inOtherLanguages: true))
        #expect(!check.fits)
        #expect(check.problem(fileName: file.fileName, device: .watch)?.contains("422 × 514") == true)
    }

    @Test func theFirstFileOfABatchSetsTheSize() {
        let files = [
            ScreenshotHandTestFiles.chosen("1.png", size: ultra),
            ScreenshotHandTestFiles.chosen("2.png", size: series10),
            ScreenshotHandTestFiles.chosen("3.png", size: ultra),
        ]
        let checks = ScreenshotHandFileCheck.checks(files, device: .watch, watch: .none)
        #expect(checks.map(\.fits) == [true, false, true])
    }

    @Test func theRuleIsOnlyForAppleWatch() {
        let files = [
            ScreenshotHandTestFiles.chosen("1.png", size: PixelSize(width: 1320, height: 2868)),
            ScreenshotHandTestFiles.chosen("2.png", size: PixelSize(width: 1290, height: 2796)),
        ]
        let allFit = ScreenshotHandFileCheck.checks(files, device: .iPhone, watch: .none).allSatisfy(\.fits)
        #expect(allFit)
    }

    @Test func folderImportSkipsWatchFilesOfAnotherSize() {
        let importer = ScreenshotFolderImporter(
            pageLocales: [StoreLocaleCatalog.locale(code: "en-US"), StoreLocaleCatalog.locale(code: "de-DE")].compactMap(\.self),
            appName: "Lumen", watchSizes: ["en-US": [ultra]]
        )
        let row = ScreenshotFolderImportRow(
            folderName: "de-DE", localeCode: "de-DE", languageName: "German", displayType: .watch,
            files: [ScreenshotHandTestFiles.chosen("01.png", size: ultra), ScreenshotHandTestFiles.chosen("02.png", size: series10)],
            skippedFiles: [], problem: nil
        )
        let result = importer.applyingWatchRule(to: [row])
        #expect(result.first?.files.map(\.fileName) == ["01.png"])
        #expect(result.first?.skippedFiles.count == 1)
    }
    #endif
}
