//
//  MakeRoomButton.swift
//  Atlas
//

import SwiftUI

/// "Make Room…", on an idea that doesn't fit: it says so before the click.
struct MakeRoomButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("Make Room…", comment: "kind:button · Ideas from Apple, chooses a word to take out")
        }
        .plainButton()
        .atlasTextStyle(.callout)
    }
}
