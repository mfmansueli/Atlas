//
//  AssistantProposedTag.swift
//  Atlas
//

import SwiftUI

/// "CC Proposed": next to an answer an assistant gave. VoiceOver reads
/// "Proposed by Claude Code".
struct AssistantProposedTag: View {
    let client: String
    var text = String(localized: "Suggested")

    var body: some View {
        HStack(spacing: Spacing.xxSmall) {
            AssistantMonogram(letters: ChangeSource.assistant(client: client).monogram ?? "AI")
            Text(text)
                .font(.subheadline)
                .lineLimit(1)
        }
        .padding(.leading, 3)
        .padding(.trailing, Spacing.xSmall)
        .padding(.vertical, 2)
        .overlay(Capsule().strokeBorder(Palette.separator2, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(text) by \(client.inSentence)"))
    }
}

#Preview {
    VStack {
        AssistantProposedTag(client: "Claude Code")
        AssistantProposedTag(client: "Claude Code", text: "Suggested")
    }
    .padding()
}
