//
//  ConnectFoundKeyTests.swift
//  AtlasTests
//

import CryptoKit
import Foundation
import Testing
@testable import Atlas

/// Board 102 on Connect's model: the key found in Downloads, Use It, the
/// check, Apple refusing its role, and nothing found; and the card's words.
@MainActor
@Suite("Connect · found key")
struct ConnectFoundKeyTests {
    private let checker = FakeKeyChecker()

    private func found() -> FoundKeyFile {
        FoundKeyFile(key: ImportedPrivateKey(fileName: "AuthKey_2X9R4HXF34.p8", pem: P256.Signing.PrivateKey().pemRepresentation))
    }

    private func model(_ lookup: DownloadsKeyLookup?) -> ConnectViewModel {
        let vm = ConnectViewModel(checker: checker) { _, _ in }
        vm.offer(lookup)
        return vm
    }

    @Test func withoutALookTheFormIsTheUsualOne() {
        #expect(model(nil).foundFileState == nil)
    }

    @Test func aFoundKeyWaitsForUseIt() {
        let vm = model(.found(found()))
        #expect(vm.foundFileState == .found)
        #expect(vm.privateKey == nil)
        #expect(!vm.showsKeyIDField, "The file's name gives the Key ID")
    }

    @Test func useItTakesTheKeyAndItsID() {
        let vm = model(.found(found()))
        vm.useFoundKey()
        #expect(vm.foundFileState == .used)
        #expect(vm.keyID == "2X9R4HXF34")
        #expect(!vm.canConnect, "Connect waits for the Issuer ID")
        vm.issuerID = TestKeys.issuerID
        #expect(vm.canConnect)
    }

    @Test func changeOffersTheFileAgain() {
        let vm = model(.found(found()))
        vm.useFoundKey()
        vm.removeKey()
        #expect(vm.foundFileState == .found)
    }

    @Test func nothingFoundAsksForTheKeyID() {
        let vm = model(.missing)
        #expect(vm.foundFileState == .missing)
        #expect(vm.showsKeyIDField)
    }

    @Test func theCheckIsGreyWhileAppleAnswers() async {
        let vm = model(.found(found()))
        vm.useFoundKey()
        vm.issuerID = TestKeys.issuerID
        var seen: FoundFileState?
        checker.whileChecking = { seen = vm.foundFileState }
        await vm.connect()
        #expect(seen == .checking)
    }

    @Test func aRefusedRoleKeepsTheFileToNameAndRetry() async {
        checker.error = AppStoreConnectError.forbidden(detail: nil)
        let vm = model(.found(found()))
        vm.useFoundKey()
        vm.issuerID = TestKeys.issuerID
        await vm.connect()
        #expect(vm.failure == .roleTooLow)
        #expect(vm.foundFileState == .failed)
        #expect(vm.refusedKey?.fileName == "AuthKey_2X9R4HXF34.p8")
        #expect(!vm.canConnect)
        checker.error = nil
        vm.retryRefusedKey()
        #expect(vm.refusedKey == nil)
        #expect(vm.privateKey?.fileName == "AuthKey_2X9R4HXF34.p8")
    }

    // MARK: - Words

    @Test func theCardSaysTheBoardsWords() throws {
        let calendar = Calendar(identifier: .gregorian)
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: 12)))
        let downloaded = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: 10, minute: 12)))
        #expect(FoundKeyCopy.foundTitle("AuthKey_ABC123.p8") == "Found AuthKey_ABC123.p8 in Downloads")
        let hint = try #require(FoundKeyCopy.foundHint(keyID: "ABC123", downloadedAt: downloaded, now: now, calendar: calendar))
        #expect(hint.hasPrefix("Key ID ABC123 · downloaded today at "))
        #expect(FoundKeyCopy.foundHint(keyID: "ABC123", downloadedAt: nil) == "Key ID ABC123")
        #expect(FoundKeyCopy.foundHint(keyID: nil, downloadedAt: nil) == nil)
        #expect(FoundKeyCopy.usedTitle(fileName: "AuthKey_ABC123.p8", keyID: "ABC123") == "AuthKey_ABC123.p8 · Key ID ABC123")
        #expect(FoundKeyCopy.usedHint == "Copied into Atlas’s keychain. You can delete the download.")
    }

    @Test func yesterdaySaysYesterday() throws {
        let calendar = Calendar(identifier: .gregorian)
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: 12)))
        let downloaded = try #require(calendar.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: 18)))
        #expect(FoundKeyCopy.downloadedText(downloaded, now: now, calendar: calendar).hasPrefix("downloaded yesterday at "))
    }
}
