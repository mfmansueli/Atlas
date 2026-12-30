//
//  PushProgressFailureRow.swift
//  Atlas
//

import SwiftUI

/// One reason something in the push failed: "2 failed · The change wasn’t
/// sent. …" over the rows it stopped, with Apple's own words behind
/// Details.
struct PushProgressFailureRow: View {
    let group: PushProgressFailureGroup

    @State private var showsDetails = false

    var body: some View {
        let copy = RefreshProblem.copy(fromText: group.reason)
        HStack(alignment: .firstTextBaseline, spacing: Spacing.xSmall) {
            Image(systemName: StatusSymbol.error.symbol)
                .foregroundStyle(Palette.err)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.tiny) {
                Text("\(group.titles.count) failed · \(copy.summary)")
                    .foregroundStyle(Palette.err)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                Text(group.itemsTitle)
                    .foregroundStyle(Palette.label2)
                    .lineLimit(2)
                    .help(group.titles.joined(separator: "\n"))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            // Selectable text drops out of a combined element: VoiceOver
            // hears the reason, then the rows.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("\(group.titles.count) failed · \(copy.summary)"))
            .accessibilityValue(Text(group.itemsTitle))
            if let details = copy.details {
                ErrorCopyDetailsButton(details: details, isPresented: $showsDetails)
            }
        }
    }
}

#Preview {
    PushProgressFailureRow(group: PushProgressFailureGroup(
        reason: "The change wasn’t sent. Apple refused the change. See Details.\nDetails: STATE_ERROR — You can’t create a new version now.",
        titles: ["Subtitle · German", "Subtitle · French"]
    ))
    .padding()
    .frame(width: 520)
}
