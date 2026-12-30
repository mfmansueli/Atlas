//
//  ErrorCopyDetailsButton.swift
//  Atlas
//

import SwiftUI

/// "Details" beside an error in Atlas's words: Apple's own text and code in
/// a popover, only when asked for. The place that has the error keeps
/// whether it's open, so a row that is one element for VoiceOver can open
/// it with an action of its own.
struct ErrorCopyDetailsButton: View {
    let details: String
    @Binding var isPresented: Bool

    private static let width: CGFloat = 360

    var body: some View {
        Button {
            isPresented.toggle()
        } label: {
            Text("Details", comment: "kind:button")
        }
        .buttonStyle(.link)
        .popover(isPresented: $isPresented, arrowEdge: .bottom) {
            Text(details)
                .atlasTextStyle(.callout)
                .foregroundStyle(Palette.label2)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: Self.width, alignment: .leading)
                .padding(Spacing.medium)
                .accessibilityIdentifier("error.details")
        }
        .accessibilityHint(Text(String(localized: "Shows Apple’s own message.", comment: "kind:accessibility-label")))
        .accessibilityIdentifier("error.details.show")
    }
}

#Preview {
    ErrorCopyDetailsButton(details: "STATE_ERROR — You can’t create a new version now.", isPresented: .constant(false))
        .padding()
}
