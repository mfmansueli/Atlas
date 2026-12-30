//
//  SubmitCautionView.swift
//  Atlas
//

import SwiftUI

/// "Apple may reject 1.4 for 4 things", with Show, over the Submit sheet's
/// groups.
struct SubmitCautionView: View {
    let caution: SubmitCaution
    let perform: (SubmitAction) -> Void

    var body: some View {
        HStack(spacing: Spacing.medium) {
            InlineMessage.warning(caution.text)
                .atlasTextStyle(.callout)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("submit.caution")
            SubmitRowButton(button: caution.button, rowTitle: caution.text, perform: perform)
                .accessibilityIdentifier("submit.caution.button")
        }
    }
}

#Preview {
    var facts = SubmitFacts(appName: "Lumen", version: SubmitFacts.Version(id: "v14", string: "1.4", line: "", release: ""))
    facts.riskCount = 4
    return SubmitCaution.risks(facts).map { SubmitCautionView(caution: $0) { _ in } }
        .frame(width: 480)
        .padding()
}
