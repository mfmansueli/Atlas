//
//  PushProgressRefusal.swift
//  Atlas
//

import SwiftUI

/// The countries or languages Apple refused for one reason: their names in
/// red, and why underneath.
struct PushProgressRefusal: View {
    let names: [String]
    let reason: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Spacing.xxSmall) {
            PushStatusIcon(state: .failed(reason))
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text(names.formatted(.list(type: .and)))
                    .foregroundStyle(Palette.err)
                Text(reason)
                    .foregroundStyle(Palette.label2)
            }
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("push.refusal")
    }
}
