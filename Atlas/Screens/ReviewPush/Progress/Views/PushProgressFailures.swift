//
//  PushProgressFailures.swift
//  Atlas
//

import SwiftUI

/// Each reason something in the push failed, once, with the rows it
/// stopped: "2 failed · The change wasn’t sent. Apple refused the change."
/// over "Subtitle · German and Subtitle · French". Scrolls past a few
/// reasons, so the list keeps its room.
struct PushProgressFailures: View {
    let groups: [PushProgressFailureGroup]

    private static let maxHeight: CGFloat = 112

    var body: some View {
        if !groups.isEmpty {
            ScrollView {
                VStack(alignment: .leading, spacing: Spacing.xxSmall) {
                    ForEach(groups) { group in
                        PushProgressFailureRow(group: group)
                    }
                }
                .font(.subheadline)
            }
            .scrollBounceBehavior(.basedOnSize)
            // As tall as the reasons, up to the most it takes.
            .frame(maxHeight: Self.maxHeight)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("push.failures")
        }
    }
}
