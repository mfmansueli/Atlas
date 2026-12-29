//
//  PushStatusIcon.swift
//  Atlas
//

import SwiftUI

/// A push row's state at its start: waiting ○, sending (spinner), done ✓,
/// failed (red), changed in App Store Connect meanwhile (a warning), or
/// not sent.
struct PushStatusIcon: View {
    let state: PushProgressState
    /// A change App Store Connect has a different value for now.
    var isConflict = false
    /// A step, a country or a language: an arrow while it's on its way, so
    /// only the change itself spins.
    var isStill = false

    var body: some View {
        Group {
            if isConflict {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(Palette.warn)
            } else {
                switch state {
                case .waiting:
                    Image(systemName: "circle")
                        .foregroundStyle(Palette.label3)
                case .sending:
                    if isStill {
                        Image(systemName: "arrow.up.circle")
                            .foregroundStyle(Palette.label2)
                    } else {
                        ProgressView()
                            .controlSize(.mini)
                    }
                case .done:
                    Image(systemName: "checkmark")
                        .foregroundStyle(Palette.label2)
                case .failed:
                    Image(systemName: "exclamationmark.circle")
                        .foregroundStyle(Palette.err)
                case .notSent:
                    Image(systemName: "minus.circle")
                        .foregroundStyle(Palette.label3)
                }
            }
        }
        .frame(width: Metrics.pushStateWidth)
        .accessibilityHidden(true)
    }
}
