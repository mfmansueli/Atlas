//
//  PushDisclosureButton.swift
//  Atlas
//

import SwiftUI

/// Opens and closes a push row or one of its steps.
struct PushDisclosureButton: View {
    let disclosure: PushRowDisclosure

    var body: some View {
        Button(action: disclosure.toggle) {
            Image(systemName: disclosure.isOpen ? "chevron.down" : "chevron.right")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.label2)
                .frame(width: Metrics.pushChevron, height: Metrics.pushChevron)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(Text(label))
        .accessibilityIdentifier(disclosure.identifier)
    }

    private var label: String {
        disclosure.isOpen
            ? String(localized: "Collapse \(disclosure.title)", comment: "kind:accessibility-label")
            : String(localized: "Expand \(disclosure.title)", comment: "kind:accessibility-label")
    }
}
