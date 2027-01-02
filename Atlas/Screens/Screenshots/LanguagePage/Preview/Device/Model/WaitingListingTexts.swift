//
//  WaitingListingTexts.swift
//  Atlas
//

import Foundation

/// The App Store texts that wait in Review & Push for one language, read
/// from the queue: the ones written for the version App Store Connect has,
/// and the ones tied to a next version it doesn't have yet.
struct WaitingListingTexts {
    let builders: [ListingChangeBuilder]

    /// - Parameter draft: the next version kept on this Mac, when there is
    ///   one.
    init(appID: StoreApp.ID, content: StorePageContent?, draft: QueuedAppVersion?) {
        builders = [
            content.map { ListingChangeBuilder(appID: appID, ids: $0.ids, versionString: $0.version.versionString) },
            draft?.listingBuilder,
        ].compactMap(\.self)
    }

    /// The new text of each of `fields` that changes in `locale`.
    func texts(in changes: [PendingChange], locale: StoreLocale, fields: [ListingField]) -> [ListingField: String] {
        var texts: [ListingField: String] = [:]
        for change in changes {
            for builder in builders {
                guard let keys = builder.keys(of: change), keys.locale == locale else { continue }
                for field in keys.fields where fields.contains(field) {
                    texts[field] = Self.text(of: field, in: change, alone: keys.fields.count == 1)
                }
            }
        }
        return texts
    }

    /// A new language's change has several fields, each with its text.
    private static func text(of field: ListingField, in change: PendingChange, alone: Bool) -> String? {
        if let part = change.creation?.fields.first(where: { $0.id == field.rawValue }) { return part.newValue }
        return alone ? change.newValue : nil
    }
}
