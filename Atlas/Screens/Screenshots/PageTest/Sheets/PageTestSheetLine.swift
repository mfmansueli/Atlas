//
//  PageTestSheetLine.swift
//  Atlas
//

import SwiftUI

/// One thing a sheet says will happen, or won't: a symbol, what, and how.
struct PageTestSheetLine: View {
    let symbol: String
    var tint = Palette.accent
    let title: String
    let detail: String
    var isLast = true

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                Image(systemName: symbol)
                    .foregroundStyle(tint)
                    .frame(width: Metrics.pageTestSymbolColumn)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Spacing.tiny) {
                    Text(title)
                        .atlasTextStyle(.headline)
                    Text(detail)
                        .atlasTextStyle(.callout)
                        .foregroundStyle(Palette.label2)
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(Spacing.medium)
            if !isLast { Divider().padding(.leading, Metrics.pageTestSymbolColumn + Spacing.xLarge) }
        }
        .accessibilityElement(children: .combine)
    }
}
