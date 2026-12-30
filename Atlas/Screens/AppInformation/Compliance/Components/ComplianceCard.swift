//
//  ComplianceCard.swift
//  Atlas
//

import SwiftUI

/// One regulation that isn't settled, or a reason the app is off sale
/// somewhere: its name, where it stands, what it asks, and under that the
/// answer's controls.
struct ComplianceCard<Status: View, Content: View>: View {
    let title: String
    let detail: String
    /// After "appInformation.compliance.".
    let identifier: String
    @ViewBuilder var status: () -> Status
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                Text(title)
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isHeader)
                status()
            }
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(Palette.label2)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("appInformation.compliance.\(identifier).detail")
            content()
        }
        .padding(Spacing.medium)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.raised, in: shape)
        .cardOutline(cornerRadius: Radius.card - 2)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("appInformation.compliance.\(identifier)")
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.card - 2, style: .continuous)
    }
}

extension ComplianceCard where Status == ComplianceStatePill {
    /// A regulation's card.
    init(rule: ComplianceRule, state: ComplianceItemState, detail: String, @ViewBuilder content: @escaping () -> Content) {
        self.init(
            title: rule.title, detail: detail, identifier: rule.rawValue, status: { ComplianceStatePill(state: state) }, content: content
        )
    }
}

#Preview {
    ComplianceCard(
        rule: .icpFilingNumber,
        state: .needsAnswer,
        detail: "Lumen is available in China mainland and has no ICP Filing Number."
    ) {
        Text("Controls")
    }
    .padding()
    .frame(width: 620)
}
