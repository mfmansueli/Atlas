//
//  AppStorePreviewHighlight.swift
//  Atlas
//

import SwiftUI

/// Marks a text on the preview with a tint and an underline: purple, the
/// same as its badge, for a suggestion nobody has accepted yet; blue for the
/// person's own change to the page people see now.
struct AppStorePreviewHighlight: ViewModifier {
    let isSuggested: Bool
    var isChanged = false

    func body(content: Content) -> some View {
        content
            .background(alignment: .bottom) {
                if isOn {
                    (isSuggested ? Palette.aiMark : Palette.accentText).frame(height: Metrics.storePreviewUnderline)
                }
            }
            .background {
                if isOn {
                    RoundedRectangle(cornerRadius: Radius.badge, style: .continuous).fill(isSuggested ? Palette.aiSurface : Palette.accentTint)
                }
            }
    }

    private var isOn: Bool { isSuggested || isChanged }
}
