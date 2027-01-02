//
//  LandscapeLookStep.swift
//  Atlas
//

import SwiftUI

/// Three looks of the same screenshot, and all the templates a click away.
struct LandscapeLookStep: View {
    @Bindable var studio: ScreenshotStudioModel
    let display: ScreenshotDisplayType
    @State private var showsAll = false

    var body: some View {
        let looks = studio.landscapeLooks(on: display)
        let chosen = studio.chosenLook(on: display)
        let first = looks.first.flatMap(shot)
        VStack(alignment: .leading, spacing: Spacing.large) {
            HStack(alignment: .top, spacing: Metrics.lookTileGap) {
                ForEach(Array(looks.enumerated()), id: \.element.id) { index, look in
                    LookTile(
                        title: look.title, line: look.line(on: display), place: (index + 1, looks.count), isSelected: look == chosen,
                        identifier: "autopilot.landscape.look.\(look.id)", action: { studio.chooseLook(look) },
                        picture: {
                            TemplateShotImage(
                                queue: studio.renderQueue, shot: shot(look), cornerRadius: Metrics.lookShotRadius,
                                aspect: LandscapeTemplateCard.aspect(of: display)
                            )
                        }
                    )
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("Look"))
            Divider()
            HStack(spacing: Spacing.small) {
                if first?.isExample == true { TemplateExamplePill() }
                Text(note(first))
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityIdentifier("autopilot.landscape.look.note")
                Button(allTitle) { showsAll = true }
                    .buttonStyle(.link)
                    .accessibilityIdentifier("autopilot.landscape.allTemplates")
            }
        }
        .sheet(isPresented: $showsAll) {
            LandscapeTemplateGallery(viewModel: studio.screenshots, display: display, inUse: chosen?.starter, changesTheSet: false) { starter in
                studio.chooseLook(starter)
            }
        }
    }

    /// The set's own look as it is; a template in the app's colors, as the
    /// run makes it.
    private func shot(_ look: LandscapeLook) -> TemplateShot? {
        switch look {
        case .current: studio.screenshots.lookShot(nil, on: display, palette: nil)
        case let .starter(starter): studio.screenshots.lookShot(starter, on: display, palette: studio.headerColors)
        }
    }

    private func note(_ shot: TemplateShot?) -> String {
        guard let shot else { return "" }
        return shot.isExample
            ? String(
                localized: "Shown with an example window until \(studio.app.name) has captures.",
                comment: "kind:note · the looks of Make Screenshots, before the app has captures"
            )
            : String(localized: "Shown with “\(shot.headline)”, from your captures.", comment: "kind:note · the looks of Make Screenshots; a caption")
    }

    /// "All 12 Templates…": the ones that work on this screen.
    private var allTitle: String {
        let count = TemplateStarter.starters(on: display).count
        return String(localized: "All \(count) Templates…", comment: "kind:button · opens the template gallery")
    }
}
