//
//  EditorFieldCounter.swift
//  Atlas
//

import SwiftUI

/// "27 / 30" beside a field's name, red once it's over App Store Connect's
/// limit. Nothing for a field without one.
struct EditorFieldCounter: View {
    let field: ListingField
    let value: String

    var body: some View {
        if let limit = field.limit {
            let counter = ListingFieldCounter(value, limit: limit)
            Group {
                if counter.isOverLimit {
                    Pill(text: counter.text, style: .danger)
                } else {
                    Text(counter.text)
                        .font(.footnote.monospaced())
                        .foregroundStyle(Palette.label2)
                }
            }
            .fixedSize()
            // One element: a pill is a stack of views, which would leave
            // the label on none of them.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(counter.accessibilityLabel))
            .accessibilityIdentifier("storePage.counter.\(field.rawValue)")
        }
    }
}
