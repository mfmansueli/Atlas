//
//  AppleWriterRow.swift
//  Atlas
//

import SwiftUI

/// "Apple, on this Mac" among who writes the suggestions, by the state of
/// Apple's model: ready, getting ready (it can be chosen and starts by
/// itself), off (Open System Settings) or not on this Mac.
struct AppleWriterRow: View {
    let state: AppleModelState
    let isSelected: Bool
    /// Settings: the pill trails, and says "Ready" also while another
    /// writer is chosen.
    var isInSettings = false
    let identifier: String
    let onSelect: () -> Void

    var body: some View {
        SuggestionWriterRow(
            writer: .apple, isSelected: isSelected && state.canBeChosen, badge: badge, badgeIsGood: state == .ready,
            badgeTrails: isInSettings, isEnabled: state.canBeChosen, line: line, lineIsWarning: state == .off, identifier: identifier, onSelect: onSelect
        ) {
            if state == .off {
                Button(String(localized: "Open System Settings", comment: "kind:button · turn on Apple Intelligence")) {
                    AppleModelCenter.openSystemSettings()
                }
                .secondaryButton()
                .accessibilityIdentifier("\(identifier).openSystemSettings")
            }
        } content: {
            EmptyView()
        }
    }

    private var badge: String? {
        switch state {
        case .ready: isSelected || isInSettings ? state.badge : nil
        case .gettingReady, .off, .unsupported, .unavailable: state.badge
        }
    }

    /// While it isn't chosen, the pill says enough about getting ready.
    private var line: String? {
        state == .gettingReady && !isSelected ? nil : state.line
    }
}

#Preview {
    VStack(spacing: Spacing.medium) {
        AppleWriterRow(state: .ready, isSelected: true, identifier: "a") {}
        AppleWriterRow(state: .gettingReady, isSelected: true, identifier: "b") {}
        AppleWriterRow(state: .off, isSelected: false, identifier: "c") {}
        AppleWriterRow(state: .unsupported, isSelected: false, identifier: "d") {}
    }
    .padding()
    .frame(width: 660)
}
