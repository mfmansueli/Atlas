//
//  SubmitSentFirst.swift
//  Atlas
//

import Foundation

/// The changes waiting in Review & Push: they go before anything is
/// submitted.
struct SubmitSentFirst: Hashable, Sendable {
    var count: Int
    /// The pages they're on, in the sidebar's order: "Store Page".
    var sections: [String]

    var title: String {
        count == 1
            ? String(localized: "1 change from Review & Push", comment: "kind:label · Submit sheet, sent before the rest")
            : String(localized: "\(count) changes from Review & Push", comment: "kind:label · Submit sheet, sent before the rest")
    }

    /// "Store Page and App Information. Apple reviews them with 1.4."
    func line(version: String?) -> String {
        let pages = sections.formatted(.list(type: .and))
        guard let version else {
            return count == 1
                ? String(localized: "\(pages). Atlas sends it first.", comment: "kind:description · Submit sheet, the page with 1 change")
                : String(localized: "\(pages). Atlas sends them first.", comment: "kind:description · Submit sheet, the pages with changes")
        }
        guard count > 1 else {
            return String(localized: "\(pages). Apple reviews it with \(version).", comment: "kind:description · Submit sheet, the page with 1 change, then 1.4")
        }
        return String(localized: "\(pages). Apple reviews them with \(version).", comment: "kind:description · Submit sheet, the pages with changes, then 1.4")
    }
}
