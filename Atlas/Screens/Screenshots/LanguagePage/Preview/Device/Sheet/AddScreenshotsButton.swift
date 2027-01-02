//
//  AddScreenshotsButton.swift
//  Atlas
//

import SwiftUI

/// Add Screenshots… in Preview, while the device has none.
struct AddScreenshotsButton: View {
    let action: () -> Void

    var body: some View {
        Button(String(localized: "Add Screenshots…", comment: "kind:button"), action: action)
            .secondaryButton()
            .fixedSize()
            .accessibilityIdentifier("screenshots.preview.add")
    }
}
