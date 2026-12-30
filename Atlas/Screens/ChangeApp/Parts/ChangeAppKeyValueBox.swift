//
//  ChangeAppKeyValueBox.swift
//  Atlas
//

import SwiftUI

/// Change the App…'s facts (README-DS §18.6, board 100): key-value rows on
/// fill-1, the keys in label2 at a fixed column, paths and branches
/// monospaced. VoiceOver reads each row as “key, value”.
struct ChangeAppKeyValueBox: View {
    let rows: [ChangeAppKeyValue]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            ForEach(rows) { row in
                HStack(alignment: .firstTextBaseline, spacing: Spacing.small) {
                    Text(row.key)
                        .foregroundStyle(Palette.label2)
                        .frame(width: Metrics.changeAppKey, alignment: .leading)
                    Text(row.value)
                        .monospaced(row.isMonospaced)
                        .textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .atlasTextStyle(.callout)
                // Not `.combine`: with a text that can be selected, the
                // row isn't there for VoiceOver.
                .accessibilityElement(children: .ignore)
                .accessibilityAddTraits(.isStaticText)
                .accessibilityLabel(Text(verbatim: "\(row.key), \(row.value)"))
            }
        }
        .padding(Spacing.medium)
        .background(Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.banner, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("changeApp.facts")
    }
}
