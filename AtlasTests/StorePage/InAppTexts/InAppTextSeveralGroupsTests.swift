//
//  InAppTextSeveralGroupsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// An app with two subscription groups: each has its own column, change and
/// localization.
@Suite("In-App Texts of several subscription groups")
struct InAppTextSeveralGroupsTests {
    private var content: InAppTextsContent {
        InAppTextsContent(
            products: [
                InAppTextProduct(id: "plus.monthly", referenceName: "Monthly", kind: .subscription, groupID: "group:plus"),
                InAppTextProduct(id: "family.yearly", referenceName: "Yearly", kind: .subscription, groupID: "group:family"),
                InAppTextProduct(id: "lifetime", referenceName: "Lifetime", kind: .inAppPurchase),
            ],
            texts: [.englishUS: ["group:plus.name": "Plus", "group:family.name": "Family"]],
            groups: InAppTextGroup.all([(resourceID: "plus", name: "Plus"), (resourceID: "family", name: "Family")]),
            groupLocalizations: ["group:plus": [.englishUS: "p-en"], "group:family": [.englishUS: "f-en"]],
            productResourceIDs: ["plus.monthly": "1", "family.yearly": "2", "lifetime": "3"],
            editableVersions: ["group:plus": "pv", "group:family": "fv"]
        )
    }

    private var builder: InAppTextChangeBuilder { InAppTextChangeBuilder(appID: "app", content: content) }

    @Test("One group keeps the key it always had")
    func oneGroup() {
        #expect(InAppTextGroup.all([(resourceID: "plus", name: "Plus")]) == [.only("plus", name: "Plus")])
        #expect(InAppTextColumn.columns(groups: [.only("plus", name: "Plus")], products: []) == [.groupName])
        #expect(InAppTextColumn.columns(groups: [], products: []).isEmpty, "Without a group there's no name to write")
    }

    @Test("Each group comes before its subscriptions, in-app purchases last")
    func order() {
        let matrix = content.matrix(primaryLocale: .englishUS, locales: [.englishUS])
        #expect(matrix.columns.map(\.id) == [
            "group:plus.name", "plus.monthly.name", "plus.monthly.description", "group:family.name", "family.yearly.name", "family.yearly.description",
            "lifetime.name", "lifetime.description",
        ])
        #expect(matrix.columns[1].title == "Monthly · name", "A name only one product has needs no group")
        #expect(builder.owners.map(\.key) == ["group:plus", "plus.monthly", "group:family", "family.yearly", "lifetime"])
    }

    @Test("Renaming the second group writes its own localization, and is read back from the queue")
    func secondGroup() throws {
        var matrix = content.matrix(primaryLocale: .englishUS, locales: [.englishUS])
        let family = try #require(matrix.columns.first { $0.id == "group:family.name" })
        matrix.edit(family, in: .englishUS, to: "Lumen Family")
        matrix.edit(family, in: .german, to: "Lumen Familie")
        let changes = builder.changes(for: matrix)
        #expect(changes.map(\.id) == ["storePage.app.inApp.group.family.en-US.name", "storePage.app.inApp.group.family.de-DE.new"])
        #expect(changes[0].requests.map(\.path) == ["/v2/subscriptionGroupLocalizations/f-en"])
        let document = try #require(StorePageWriteDocument.decode(changes[1].requests[0].body))
        #expect(document.data.relationships?["version"]?.data.id == "fv")
        #expect(builder.changeIDs(for: family, in: .englishUS).contains(changes[0].id))

        var fresh = content.matrix(primaryLocale: .englishUS, locales: [.englishUS])
        builder.apply(changes, to: &fresh)
        #expect(fresh.value(family, in: .englishUS) == "Lumen Family")
        #expect(fresh.value(family, in: .german) == "Lumen Familie")
        #expect(fresh.value(fresh.columns[0], in: .englishUS) == "Plus")
    }
}
