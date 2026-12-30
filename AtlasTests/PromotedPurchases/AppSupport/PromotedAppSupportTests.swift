//
//  PromotedAppSupportTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Whether the app can finish a purchase made on the App Store: found in
/// the project, or said by the person.
@MainActor
@Suite("Promoted purchases · the app's code")
struct PromotedAppSupportTests {
    private func project(_ files: [String: String]) throws -> URL {
        let root = FileManager.default.temporaryDirectory.appending(path: "PromotedSupport-\(UUID().uuidString)", directoryHint: .isDirectory)
        for (path, text) in files {
            let url = root.appending(path: path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try text.write(to: url, atomically: true, encoding: .utf8)
        }
        return root
    }

    @Test func purchaseIntentIsFoundWithItsLine() throws {
        let root = try project(["App/Store.swift": "import StoreKit\n\nfor await intent in PurchaseIntent.intents {}\n"])
        defer { try? FileManager.default.removeItem(at: root) }
        let scan = try #require(PromotedAppSupportScanner.scan(folder: root))
        #expect(scan.evidence == PromotedAppSupport.Evidence(what: "PurchaseIntent", file: "App/Store.swift", line: 3))
    }

    @Test func commentsTestsAndOtherCodeDontCount() throws {
        let root = try project([
            "App/Store.swift": "// TODO: PurchaseIntent\nlet a = 1\n",
            "AppTests/StoreTests.swift": "PurchaseIntent.intents\n",
            "Pods/Store.swift": "PurchaseIntent.intents\n",
        ])
        defer { try? FileManager.default.removeItem(at: root) }
        let scan = try #require(PromotedAppSupportScanner.scan(folder: root))
        #expect(scan.evidence == nil)
        #expect(PromotedAppSupportScanner.scan(folder: root.appending(path: "nothing")) == nil)
    }

    @Test(arguments: ["func paymentQueue(_ q: SKPaymentQueue, shouldAddStorePayment p: SKPayment, for s: SKProduct) -> Bool", "readyForPromotedProduct"])
    func theOlderWaysCount(line: String) {
        #expect(PromotedAppSupportScanner.evidence(in: line, file: "a.swift") != nil)
    }

    @Test func theCodeWaitsForABuildUntilAnotherVersionIsOut() {
        let store = PromotedAppSupportStore(defaults: nil)
        let now = Date(timeIntervalSince1970: 1000)
        #expect(store.state(for: "1", liveVersion: "1.4") == .unknown)
        store.note(PromotedAppSupport.Scan(evidence: nil, readAt: now), for: "1", liveVersion: "1.4")
        #expect(store.state(for: "1", liveVersion: "1.4") == .missing)
        let evidence = PromotedAppSupport.Evidence(what: "PurchaseIntent", file: "a.swift", line: 1)
        store.note(PromotedAppSupport.Scan(evidence: evidence, readAt: now), for: "1", liveVersion: "1.4")
        #expect(store.state(for: "1", liveVersion: "1.4") == .waitingForBuild)
        #expect(store.state(for: "1", liveVersion: "1.5") == .supported)
    }

    @Test func theAnswerIsKeptAndThePersonKnowsBest() {
        let defaults = MCPTestFixtures.defaults()
        PromotedAppSupportStore(defaults: defaults).note(.notYet, for: "1", liveVersion: nil)
        let store = PromotedAppSupportStore(defaults: defaults)
        #expect(store.state(for: "1", liveVersion: nil) == .missing)
        store.note(.canFinish, for: "1", liveVersion: nil)
        store.note(PromotedAppSupport.Scan(evidence: nil, readAt: .now), for: "1", liveVersion: nil)
        #expect(store.state(for: "1", liveVersion: nil) == .supported)
        #expect(store.state(for: "2", liveVersion: nil) == .unknown)
    }

    @Test func aProjectIsReadAgainWhileTheCodeIsMissing() {
        let store = PromotedAppSupportStore(defaults: nil)
        let now = Date(timeIntervalSince1970: 1000)
        #expect(store.needsScan("1", now: now))
        store.note(PromotedAppSupport.Scan(evidence: nil, readAt: now), for: "1", liveVersion: nil)
        #expect(store.needsScan("1", now: now))
        store.note(PromotedAppSupport.Scan(evidence: .init(what: "PurchaseIntent", file: "a.swift", line: 1), readAt: now), for: "1", liveVersion: nil)
        #expect(!store.needsScan("1", now: now.addingTimeInterval(60)))
        #expect(store.needsScan("1", now: now.addingTimeInterval(PromotedAppSupportStore.freshness + 1)))
    }
}
