//
//  SubmitCheckboxStyle.swift
//  Atlas
//

import SwiftUI

/// The Submit sheet's checkbox: 16 pt, radius 5, blue when it's on. The
/// row's text toggles it too.
struct SubmitCheckboxStyle: ToggleStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorSchemeContrast) private var contrast

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: Spacing.medium) {
                box(isOn: configuration.isOn)
                configuration.label
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(SubmitRowButtonStyle())
    }

    private func box(isOn: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.checkbox, style: .continuous)
        return shape
            .fill(isOn ? Palette.accent : isEnabled ? Palette.raised : Palette.fill1)
            .overlay {
                if !isOn { shape.strokeBorder(contrast == .increased ? Palette.label2 : Palette.separator2, lineWidth: 1) }
            }
            .overlay {
                if isOn {
                    Image(systemName: "checkmark")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(.white)
                }
            }
            .frame(width: Metrics.submitCheckboxSize, height: Metrics.submitCheckboxSize)
            .accessibilityHidden(true)
    }
}
