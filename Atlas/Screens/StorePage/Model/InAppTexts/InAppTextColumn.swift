//
//  InAppTextColumn.swift
//  Atlas
//

import Foundation

/// One column of the In-App Texts matrix: a group's name, or a product's
/// name or description.
struct InAppTextColumn: Identifiable, Hashable, Sendable {
    /// `group.name` (`group:<resourceID>.name` with several groups), or
    /// `<productID>.name` / `<productID>.description`.
    let id: String
    /// "Group name", "Lumen Plus · group name" with several groups, or
    /// "Monthly · name".
    let title: String
    let field: InAppTextField
    /// Nil for a group's name.
    let productID: String?
    /// What the text belongs to: `InAppTextGroup.id` or the product ID.
    let ownerKey: String

    /// The name of the app's one group.
    static let groupName = InAppTextColumn(
        id: "\(InAppTextGroup.onlyKey).name",
        title: InAppTextField.subscriptionGroupName.title,
        field: .subscriptionGroupName,
        productID: nil,
        ownerKey: InAppTextGroup.onlyKey
    )

    /// Each group's name with its subscriptions' names and descriptions,
    /// then the in-app purchases'.
    static func columns(groups: [InAppTextGroup], products: [InAppTextProduct]) -> [InAppTextColumn] {
        let names = Dictionary(grouping: products, by: \.referenceName)
        let groupNames = Dictionary(groups.map { ($0.id, $0.referenceName) }) { first, _ in first }
        return arranged(groups: groups, products: products, group: { [column(for: $0)] }, product: { product in
            // "Monthly" in two groups: each says which group it's in.
            let isShared = (names[product.referenceName]?.count ?? 0) > 1
            let group = isShared ? product.groupID.flatMap { groupNames[$0] } : nil
            let name = [group, product.referenceName].compactMap(\.self).filter { !$0.isEmpty }.joined(separator: " · ")
            return [product.kind.nameField, product.kind.descriptionField].map { field in
                InAppTextColumn(
                    id: "\(product.id).\(field.isDescription ? "description" : "name")",
                    title: "\(name) · \(field.columnSuffix)",
                    field: field,
                    productID: product.id,
                    ownerKey: product.id
                )
            }
        })
    }

    private static func column(for group: InAppTextGroup) -> InAppTextColumn {
        guard group.isOneOfSeveral else { return groupName }
        return InAppTextColumn(
            id: "\(group.id).name",
            title: String(localized: "\(group.referenceName) · group name", comment: "kind:table-header · a subscription group’s name, in an app with several"),
            field: .subscriptionGroupName,
            productID: nil,
            ownerKey: group.id
        )
    }

    /// The order the columns and Review & Push follow: each group before
    /// its subscriptions, then what's in no group.
    static func arranged<Element>(
        groups: [InAppTextGroup], products: [InAppTextProduct],
        group: (InAppTextGroup) -> [Element], product: (InAppTextProduct) -> [Element]
    ) -> [Element] {
        let known = Set(groups.map(\.id))
        return groups.flatMap { item in group(item) + products.filter { $0.groupID == item.id }.flatMap(product) }
            + products.filter { $0.groupID.map(known.contains) != true }.flatMap(product)
    }
}
