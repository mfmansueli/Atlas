//
//  SampleMenuItem.swift
//  Atlas
//

import SwiftUI

/// One action in the Sample App's menu, highlighted on hover.
struct SampleMenuItem: View {
    let title: String
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Spacing.xSmall)
                .frame(height: 28)
                .background(isHovered ? Palette.fill1 : .clear, in: RoundedRectangle(cornerRadius: Radius.menuRow, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
    }
}
