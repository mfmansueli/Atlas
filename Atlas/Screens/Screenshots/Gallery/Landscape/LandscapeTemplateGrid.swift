//
//  LandscapeTemplateGrid.swift
//  Atlas
//

import SwiftUI

/// The templates that work on a landscape screen, two to a row at any
/// window size: in the gallery's sheet and, before the set has a template,
/// on its page.
struct LandscapeTemplateGrid: View {
    let viewModel: ScreenshotsViewModel
    let display: ScreenshotDisplayType
    let inUse: TemplateStarter?
    /// Picks a run's look, which Free's limit doesn't apply to, as on
    /// iPhone.
    var isForRun = false
    /// A template that's part of Pro, picked in Free.
    var onLocked: (TemplateStarter) -> Void = { _ in }
    var onUse: (TemplateStarter) -> Void
    @Environment(ProGate.self) private var pro: ProGate?

    private let columns = Array(
        repeating: GridItem(.flexible(), spacing: Metrics.templateCardColumnGap, alignment: .top), count: 2
    )

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.xLarge) {
            ForEach(TemplateStarter.starters(in: viewModel.galleryStyle, on: display)) { starter in
                let isLocked = !isForRun && !pro.mayUse(starter, inUse: inUse)
                LandscapeTemplateCard(
                    starter: starter, display: display, queue: viewModel.renderQueue,
                    shots: viewModel.templateShots(starter, on: display), isInUse: starter == inUse,
                    isForRun: isForRun, isLocked: isLocked, showsProMark: !isForRun && (isLocked || pro.marks(starter))
                ) {
                    if isLocked { onLocked(starter) } else { onUse(starter) }
                }
                .task { viewModel.lookUpRatings(for: starter) }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screenshots.gallery")
    }
}
