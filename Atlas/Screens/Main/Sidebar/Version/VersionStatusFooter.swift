//
//  VersionStatusFooter.swift
//  Atlas
//

import SwiftUI

/// The sidebar's footer: the version's status, in view from every
/// section, with the one thing to do when there is one. A click does it,
/// or opens the Overview's version card.
struct VersionStatusFooter: View {
    let summary: VersionStatusSummary
    /// A sidebar shorter than 600 pt: 6 pt above and below, not 8.
    var isCompact = false
    /// On Overview the version card has the page's one filled button, so
    /// this one is neutral (README-DS §19).
    var isNeutral = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                Circle()
                    .fill(Self.color(summary.tone))
                    .frame(width: 8, height: 8)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(summary.title)
                        .font(.callout.weight(.semibold))
                        .lineLimit(1)
                    if !summary.text.isEmpty {
                        Text(summary.text)
                            .font(.subheadline)
                            .foregroundStyle(Palette.label2)
                            // "Approved · ready to release" beside Release…
                            // needs both lines in the narrowest sidebar.
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let title = summary.action?.title { button(title) }
            }
            .padding(.leading, 10)
            .padding(.trailing, Spacing.small)
            .padding(.vertical, isCompact ? Spacing.xSmall : Spacing.small)
            .background(Palette.fill1, in: shape)
            .overlay(shape.strokeBorder(Palette.separator, lineWidth: 0.5))
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(summary.accessibilityText))
        .accessibilityHint(Text(summary.action?.title ?? String(localized: "Opens Overview")))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("sidebar.version")
    }

    private func button(_ title: String) -> some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(isNeutral ? Palette.label : .white)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 9)
            .frame(height: 22)
            .background(isNeutral ? Palette.raised : Palette.accent, in: Capsule())
            .overlay {
                if isNeutral { Capsule().strokeBorder(Palette.separator2, lineWidth: 0.5) }
            }
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.banner, style: .continuous)
    }

    static func color(_ tone: VersionStatusSummary.Tone) -> Color {
        switch tone {
        case .neutral: Palette.label3
        case .active: Palette.accent
        case .good: Palette.ok
        case .warning: Palette.warnMark
        case .bad: Palette.errMark
        }
    }
}

#Preview {
    VStack {
        VersionStatusFooter(summary: VersionStatusSummary(versionString: "1.4", phase: .prepare)) {}
        VersionStatusFooter(
            summary: VersionStatusSummary(versionString: "1.4", phase: .prepare).preparing(.init(answers: 4)), isNeutral: true
        ) {}
        VersionStatusFooter(summary: VersionStatusSummary(versionString: "1.4", phase: .phased(day: 3, isPaused: false))) {}
        VersionStatusFooter(summary: VersionStatusSummary(versionString: "1.4", phase: .rejected)) {}
        VersionStatusFooter(summary: VersionStatusSummary(versionString: "1.4", phase: .pendingDeveloperRelease)) {}
    }
    .frame(width: 240)
    .padding()
}
