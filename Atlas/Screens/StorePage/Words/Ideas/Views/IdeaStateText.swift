//
//  IdeaStateText.swift
//  Atlas
//

import SwiftUI

/// Why an idea has no button: the app has it already.
struct IdeaStateText: View {
    let text: String

    var body: some View {
        Text(text)
            .atlasTextStyle(.callout)
            .foregroundStyle(Palette.label2)
            .multilineTextAlignment(.trailing)
            .fixedSize(horizontal: false, vertical: true)
    }
}
