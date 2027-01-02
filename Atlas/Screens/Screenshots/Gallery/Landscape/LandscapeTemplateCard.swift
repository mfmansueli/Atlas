//
//  LandscapeTemplateCard.swift
//  Atlas
//

import SwiftUI

/// A template for Mac or Apple Vision Pro: its picture with the app's own
/// windows, its name (and In use), a line, and a Secondary button: the
/// sheet's one blue button is in its footer.
struct LandscapeTemplateCard: View {
    let starter: TemplateStarter
    let display: ScreenshotDisplayType
    let queue: ScreenshotRenderQueue
    let shots: [TemplateShot]
    let isInUse: Bool
    /// Picked as the run's look rather than the set's template: there's
    /// nothing to start over.
    var isForRun = false
    /// Part of Pro in Free: the button carries the PRO chip and opens the
    /// paywall.
    var isLocked = false
    /// The chip alone, in the Sample App: nothing is locked there.
    var showsProMark = false
    var onUse: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            VStack(alignment: .leading, spacing: Spacing.small) {
                LandscapeTemplatePreview(queue: queue, shots: shots, aspect: Self.aspect(of: display), isInUse: isInUse)
                HStack(spacing: Spacing.small) {
                    Text(starter.windowTitle)
                        .atlasTextStyle(.headline)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if isExample { TemplateExamplePill() }
                    if isInUse { Pill(text: isForRun ? String(localized: "Chosen") : String(localized: "In use"), style: .accent) }
                }
                // As tall with the pill as without it, so a row's buttons line up.
                .frame(minHeight: Spacing.xLarge)
                Text(starter.windowSummary(on: display))
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(Self.label(starter, display: display, isInUse: isInUse)))
            .accessibilityValue(isExample ? Text("Example") : Text(verbatim: ""))
            .accessibilityIdentifier("screenshots.gallery.card.\(starter.rawValue).summary")
            Button(action: onUse) {
                HStack(spacing: Spacing.xSmall) {
                    Text(buttonTitle)
                    if isLocked || showsProMark { ProChip(isOnAccent: false) }
                }
            }
            .buttonStyle(.bordered)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .disabled(isForRun && isInUse)
            .accessibilityLabel(Text("\(buttonTitle): \(starter.windowTitle)"))
            .accessibilityValue(isLocked ? Text(String(localized: "Part of Pro", comment: "kind:accessibility-label")) : Text(verbatim: ""))
            .accessibilityIdentifier("screenshots.starter.\(starter.rawValue)")
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.gallery.card.\(starter.rawValue)")
    }

    private var isExample: Bool { shots.first?.isExample == true }

    private var buttonTitle: String {
        isInUse && !isForRun ? String(localized: "Start Over from This") : String(localized: "Use This Template")
    }

    static func aspect(of display: ScreenshotDisplayType) -> CGFloat {
        let size = display.defaultPixelSize
        return CGFloat(size.width) / CGFloat(max(size.height, 1))
    }

    /// "Bold Stack, template, not in use. Heavy type, and a window that
    /// leans in."
    static func label(_ starter: TemplateStarter, display: ScreenshotDisplayType, isInUse: Bool) -> String {
        let summary = starter.windowSummary(on: display)
        return isInUse
            ? String(localized: "\(starter.windowTitle), template, in use. \(summary)", comment: "kind:accessibility-label · a screenshot template's card")
            : String(localized: "\(starter.windowTitle), template, not in use. \(summary)", comment: "kind:accessibility-label · a screenshot template's card")
    }
}
