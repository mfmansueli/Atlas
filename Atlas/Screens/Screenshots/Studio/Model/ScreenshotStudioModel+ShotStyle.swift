//
//  ScreenshotStudioModel+ShotStyle.swift
//  Atlas
//

import Foundation

/// The plan's Screenshot style: the design source's own directions,
/// gallery templates picked in the template picker (shown as previews on
/// the plan), or the current template kept.
extension ScreenshotStudioModel {
    func setShotStyle(_ style: AutopilotShotStyle) {
        updatePlan { $0.runChoice.shotStyle = style }
    }

    /// Adds a gallery template, or takes it out: a fourth replaces the last.
    func toggleShotTemplate(_ starter: TemplateStarter) {
        let picks = run?.plan.screenshotTemplates ?? []
        updatePlan { $0.runChoice.shotTemplates = AutopilotShotStyle.toggling(starter.title, in: picks) }
    }

    /// The picked gallery templates, in the order they were picked.
    var shotTemplatePicks: [TemplateStarter] {
        StarterDirectionMaker.starters(named: run?.plan.screenshotTemplates ?? [])
    }

    /// 1, 2, 3 for a picked template; nil when it isn't picked.
    func shotTemplateNumber(_ starter: TemplateStarter) -> Int? {
        shotTemplatePicks.firstIndex(of: starter).map { $0 + 1 }
    }

    /// The set's template version ("v4"), nil when it has none to keep.
    var keptTemplateVersion: Int? {
        guard screenshots.document?.template != nil else { return nil }
        return screenshots.document?.history?.currentNumber ?? 1
    }

    /// Who makes the directions: the design AI (the project's, or without
    /// one, the assistant's from the app's own design), else Atlas.
    var shotStyleDesigner: String {
        plannedDesignKind.usesDesignAI ? headerDesignerName : String(localized: "Atlas")
    }

    /// What to make's line: who captures, who designs (in which brand) and
    /// who localizes. Without a design project Atlas designs, so it
    /// doesn't promise a design AI or a brand there isn't.
    var guidedMakeIntro: String {
        // Only screenshots to make: no mix to choose.
        guard guidedMakeableParts.count > 1 else { return guidedScreenshotsIntro }
        guard let brand = shotStyleBrand else {
            return String(localized: "Choose any mix. \(assistantTitle) captures the real app, and Atlas designs, localizes and checks every image.")
        }
        return String(localized: "Choose any mix. \(assistantTitle) captures the real app, \(shotStyleDesigner) designs it in \(brand), and Atlas localizes and checks every image.")
    }

    /// What to make's line when the app can have only screenshots: on Mac
    /// and Apple Vision Pro they're designed like iPhone's, and Apple
    /// Watch's are the captures themselves.
    private var guidedScreenshotsIntro: String {
        if family == .watch {
            return String(
                localized: "\(assistantTitle) captures the real app in each language, and Atlas checks every image.",
                comment: "kind:description · What to make, for an app only for Apple Watch"
            )
        }
        return String(
            localized: "\(assistantTitle) captures the real app, and Atlas localizes and checks every image.",
            comment: "kind:description · What to make, for an app only for Mac or Apple Vision Pro"
        )
    }

    /// The brand the design AI works in, if any: the design project's, or
    /// the app's own design when the assistant designs without one.
    var shotStyleBrand: String? {
        if let project = designProject { return project.kind.usesDesignAI ? project.displayName : nil }
        return plannedDesignKind.usesDesignAI ? String(localized: "the app’s own design") : nil
    }

    /// The template picker's line under its title.
    var shotTemplatePickerNote: String {
        let inBrand = shotStyleBrand.map { String(localized: " in \($0)") } ?? ""
        return String(localized: """
        \(shotStyleDesigner) makes one direction\(inBrand) per template you pick, with \(app.name)’s captions and captures. You choose one.
        """)
    }

    /// "2 of 3 picked.", and what a fourth does once three are.
    var shotTemplatesPickedText: String {
        let count = shotTemplatePicks.count
        let maximum = AutopilotShotStyle.maximumTemplates
        if count == 0 { return String(localized: "Pick at least one, up to \(maximum).") }
        if count < maximum { return String(localized: "\(count) of \(maximum) picked.") }
        return String(localized: "\(count) of \(maximum) picked. Picking another replaces the last.")
    }
}
