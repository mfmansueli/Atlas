//
//  PromoteAnotherButton.swift
//  Atlas
//

import SwiftUI

/// Promote Another…, beside the page's segments once something is
/// promoted (under the list on a narrow page). At 20 it's off and says why.
struct PromoteAnotherButton: View {
    let model: PromotedPurchasesModel

    var body: some View {
        if model.reading == .loaded, !model.state.rows.isEmpty {
            let isFull = model.state.isFull
            Button(String(localized: "Promote Another…", comment: "kind:button")) { model.sheet = .promote(nil) }
                .secondaryButton()
                .disabled(isFull)
                .help(isFull ? PromotedPurchaseList.fullText : "")
                .accessibilityHint(Text(verbatim: isFull ? PromotedPurchaseList.fullText : ""))
                .accessibilityIdentifier("pricing.promoted.another")
        }
    }
}
