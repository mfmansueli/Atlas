//
//  DebugStorePageContent+TwoGroups.swift
//  Atlas
//

#if DEBUG
import Foundation

/// In-App Texts of an app with two subscription groups, each with a
/// "Monthly" (`store-iap-groups`).
extension DebugStorePageContent {
    static var inAppTextsInTwoGroups: InAppTextsContent {
        var content = inAppTexts
        let groups = InAppTextGroup.all([("lumen-plus-group", "Lumen Plus"), ("lumen-studio-group", "Lumen Studio")])
        let (plus, studio) = (groups[0].id, groups[1].id)
        let monthly = InAppTextProduct(id: "lumen.studio.monthly", referenceName: "Monthly", kind: .subscription, groupID: studio)
        content.products = content.products.map { product in
            guard product.kind == .subscription else { return product }
            var product = product
            product.groupID = plus
            return product
        } + [monthly]
        content.groups = groups
        content.texts = content.texts.mapValues { columns in
            var columns = columns
            columns["\(plus).name"] = columns.removeValue(forKey: InAppTextColumn.groupName.id)
            return columns
        }
        content.texts[.englishUS]?.merge([
            "\(studio).name": "Lumen Studio", "\(monthly.id).name": "Lumen Studio Monthly", "\(monthly.id).description": "Journals you share with a team",
        ]) { _, new in new }
        content.groupLocalizations = [plus: content.groupLocalizations[InAppTextGroup.onlyKey] ?? [:], studio: [.englishUS: "studio-en-US"]]
        content.productResourceIDs[monthly.id] = "resource-\(monthly.id)"
        content.productLocalizations[monthly.id] = [.englishUS: "\(monthly.id)-en-US"]
        content.editableVersions[InAppTextGroup.onlyKey] = nil
        content.editableVersions.merge([plus: "lumen-plus-group-v1", studio: "lumen-studio-group-v1", monthly.id: "\(monthly.id)-v1"]) { _, new in new }
        return content
    }
}
#endif
