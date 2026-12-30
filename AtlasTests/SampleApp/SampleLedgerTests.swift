//
//  SampleLedgerTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// What was pushed in the Sample App shows as Lumen Journal's own, also
/// after Atlas is opened again.
@MainActor
@Suite("Sample App · ledger", .sampleStage)
struct SampleLedgerTests {
    private typealias Content = SampleStorePageContent
    private let content = Content.lumen(versionID: Content.editableVersionID)

    private func subtitle(_ text: String) -> PendingChange {
        let builder = ListingChangeBuilder(appID: SampleApps.AppID.lumen, ids: content.ids, versionString: content.version.versionString)
        let key = ListingFieldKey(.german, .subtitle)
        let id = content.ids.localizationID(for: key.locale, at: .app) ?? key.id
        let type = ListingChangeBuilder.appInfoLocalizationType
        return PendingChange(
            id: builder.changeID(for: key), appID: SampleApps.AppID.lumen, section: .storePage, group: "Store Page", title: key.title,
            oldValue: "", newValue: text,
            requests: [ListingChangeBuilder.patch(path: "/v1/\(type)/\(id)", type: type, id: id, attributes: [ListingField.subtitle.rawValue: text])]
        )
    }

    @Test func aPushedTextIsTheStorePagesOwn() {
        let ledger = SampleLedger(folder: SampleFolder(root: nil))
        ledger.keep(subtitle("Erste Fassung"))
        ledger.keep(subtitle("Zweite Fassung"))
        #expect(ledger.record.pushed.count == 1, "The newest push of a field wins")
        #expect(ledger.applying(to: content, appID: SampleApps.AppID.lumen).texts[.german]?[.subtitle] == "Zweite Fassung")
        #expect(ledger.applying(to: content, appID: "another").texts[.german]?[.subtitle] == content.texts[.german]?[.subtitle])
    }

    @Test func itOutlivesTheApp() {
        let root = URL.temporaryDirectory.appending(path: "SampleLedgerTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: root) }
        let folder = SampleFolder(root: root)
        let ledger = SampleLedger(folder: folder)
        let state = SampleReleaseState(.prepare, review: SampleReviewSnapshots.snapshot())
        ledger.follow(state)
        ledger.keep(subtitle("Bleibt"))
        state.move(to: .waiting)

        let again = SampleLedger(folder: folder)
        #expect(again.record.pushed.map(\.newValue) == ["Bleibt"])
        #expect(again.record.phase == .waiting)
        let next = SampleReleaseState(.prepare, review: SampleReviewSnapshots.snapshot())
        again.follow(next)
        #expect(next.phase == .waiting)
    }
}
