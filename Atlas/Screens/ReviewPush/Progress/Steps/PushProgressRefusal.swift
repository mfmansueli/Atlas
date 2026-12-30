//
//  PushProgressRefusal.swift
//  Atlas
//

import SwiftUI

/// The countries or languages Apple refused for one reason: their names in
/// red, and why underneath, Apple's own words behind Details.
struct PushProgressRefusal: View {
    let names: [String]
    let reason: String

    @State private var showsDetails = false

    var body: some View {
        let copy = RefreshProblem.copy(fromText: reason)
        HStack(alignment: .firstTextBaseline, spacing: Spacing.xxSmall) {
            PushStatusIcon(state: .failed(reason))
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(names.formatted(.list(type: .and)))
                    .foregroundStyle(Palette.err)
                Text(copy.summary)
                    .foregroundStyle(Palette.label2)
                if let details = copy.details {
                    ErrorCopyDetailsButton(details: details, isPresented: $showsDetails)
                }
            }
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("push.refusal")
    }
}
