//
//  MonogramTag.swift
//  Atlas
//

import SwiftUI

/// The assistant's monogram on its own ("CC" for Claude Code), for cells
/// too small for `SourceTag`'s full "Proposed by Claude Code".
struct MonogramTag: View {
    let client: String

    var body: some View {
        AssistantMonogram(letters: ChangeSource.assistant(client: client).monogram ?? "AI")
            .accessibilityHidden(false)
            .accessibilityLabel(Text("Suggested by \(client.inSentence)"))
    }
}
