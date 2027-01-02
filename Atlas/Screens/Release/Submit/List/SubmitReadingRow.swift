//
//  SubmitReadingRow.swift
//  Atlas
//

import SwiftUI

/// One thing the Submit sheet reads: read ✓, being read (the only
/// spinner), or still to come ○.
struct SubmitReadingRow: View {
    let title: String
    let isDone: Bool
    let isCurrent: Bool

    var body: some View {
        HStack(spacing: Spacing.small) {
            PushStatusIcon(state: isDone ? .done : isCurrent ? .sending : .waiting)
            Text(title)
                .atlasTextStyle(.body)
                .foregroundStyle(isDone ? Palette.label : Palette.label2)
        }
        .frame(minHeight: Metrics.pushStateWidth)
    }
}
