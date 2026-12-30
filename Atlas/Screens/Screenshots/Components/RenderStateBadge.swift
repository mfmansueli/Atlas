//
//  RenderStateBadge.swift
//  Atlas
//

import SwiftUI

/// The state under a thumbnail: an icon and a word, so the state never
/// relies on color alone. What the App Store has is a quiet check, Not
/// pushed a blue dot, a failed check a red warning with its reason. Where
/// "On the App Store" doesn't fit under a narrow thumbnail, the check
/// stands for it, with the words in its help tag; VoiceOver hears them from
/// the cell.
struct RenderStateBadge: View {
    let state: ScreenshotCellState
    /// The state in words; for a live one, where the set is
    /// (`ScreenshotsPlace`).
    let title: String
    var isRendering = false

    var body: some View {
        Group {
            if state == .live, !isRendering {
                ViewThatFits(in: .horizontal) {
                    content
                    icon
                }
            } else {
                content
            }
        }
        .font(.footnote.weight(.medium))
        .foregroundStyle(foreground)
        .padding(.horizontal, 5)
        .padding(.vertical, 1)
        .background(background, in: Capsule())
        .overlay {
            if isOutlined { Capsule().strokeBorder(Palette.separator2, lineWidth: 0.5) }
        }
        .help(isRendering ? "" : title)
        .accessibilityHidden(true)
    }

    private var content: some View {
        HStack(spacing: 3) {
            if isRendering {
                ProgressView().controlSize(.mini)
            } else {
                icon
            }
            Text(isRendering ? String(localized: "Rendering") : title)
                .lineLimit(1)
                .truncationMode(.tail)
        }
    }

    @ViewBuilder
    private var icon: some View {
        switch state {
        case .live, .uploadedByHand:
            Image(systemName: "checkmark").imageScale(.small)
        case .notPushed, .handNew, .handReplaced:
            Circle().fill(Palette.unsaved).frame(width: 6, height: 6)
        case .willBeDeleted:
            Image(systemName: "trash").imageScale(.small)
        case .failed:
            Image(systemName: "exclamationmark.triangle.fill").imageScale(.small)
        case .fallback:
            Image(systemName: "arrow.uturn.backward").imageScale(.small)
        case .restored:
            Image(systemName: "clock.arrow.circlepath").imageScale(.small)
        case .noCaption, .noCapture, .empty:
            EmptyView()
        }
    }

    private var foreground: Color {
        if isRendering { return Palette.label2 }
        return switch state {
        case .notPushed, .handNew, .handReplaced: Palette.accentText
        case .failed, .willBeDeleted: Palette.err
        case .noCaption, .noCapture, .fallback, .empty: Palette.label3
        default: Palette.label2
        }
    }

    private var background: Color {
        if isRendering { return .clear }
        return switch state {
        case .notPushed, .handNew, .handReplaced: Palette.accentTint
        case .failed, .willBeDeleted: Palette.errTint
        case .restored: Palette.fill2
        default: .clear
        }
    }

    private var isOutlined: Bool {
        if isRendering { return true }
        return switch state {
        case .noCaption, .noCapture, .fallback, .empty: true
        default: false
        }
    }
}
