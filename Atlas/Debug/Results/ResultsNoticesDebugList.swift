//
//  ResultsNoticesDebugList.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Results' notifications as macOS would show them (board 98 `d-notif`):
/// the title and body each sends, one under the other.
struct ResultsNoticesDebugList: View {
    let notices: [ResultNotice]

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.medium) {
            ForEach(notices, id: \.identifier) { notice in
                HStack(alignment: .top, spacing: Spacing.medium) {
                    Image(systemName: "chart.line.uptrend.xyaxis")
                        .foregroundStyle(Palette.label2)
                    VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                        Text(notice.title).atlasTextStyle(.headline)
                        Text(notice.body).atlasTextStyle(.callout).foregroundStyle(Palette.label2)
                    }
                }
                .padding(Spacing.medium)
                .frame(width: 360, alignment: .leading)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("results.notice.\(notice.kind.rawValue)")
            }
        }
    }
}
#endif
