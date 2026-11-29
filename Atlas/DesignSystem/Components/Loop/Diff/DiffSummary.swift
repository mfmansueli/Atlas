//
//  DiffSummary.swift
//  Atlas
//

import SwiftUI

/// The files a change made in the app's code (README-DS §18.6, board
/// 100): one row per file with its monospaced path, “+N” in ok and “−N” in
/// err, and an optional neutral pill, inside a hairline box. Colour isn't
/// alone: the signs say added and removed, and VoiceOver reads the counts.
struct DiffSummary: View {
    let files: [DiffFile]

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Radius.banner, style: .continuous)
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(files.enumerated()), id: \.element.id) { index, file in
                if index > 0 { Divider() }
                row(file)
            }
        }
        .clipShape(shape)
        .overlay(shape.strokeBorder(Palette.separator2, lineWidth: contrast == .increased ? 1 : 0.5))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("diff.summary")
    }

    private func row(_ file: DiffFile) -> some View {
        HStack(spacing: Spacing.small) {
            Text(file.path)
                .atlasTextStyle(.callout)
                .monospaced()
                .lineLimit(1)
                .truncationMode(.middle)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let pill = file.pill {
                Pill(text: pill)
            }
            Text(verbatim: "+\(file.added)")
                .foregroundStyle(Palette.ok)
            Text(verbatim: "−\(file.removed)")
                .foregroundStyle(Palette.err)
        }
        .atlasTextStyle(.callout)
        .monospacedDigit()
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.xSmall)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(file.accessibilityText))
    }
}

#Preview {
    DiffSummary(files: [
        DiffFile(path: "Alba/Onboarding/OnboardingView.swift", added: 24, removed: 6),
        DiffFile(path: "Alba/Onboarding/FreeWeekCard.swift", added: 58, removed: 0, pill: "New"),
        DiffFile(path: "Alba/Resources/Localizable.xcstrings", added: 46, removed: 0, pill: "23 languages"),
    ])
    .padding()
    .frame(width: 500)
}
