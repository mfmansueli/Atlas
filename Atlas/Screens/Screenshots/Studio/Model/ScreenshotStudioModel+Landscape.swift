//
//  ScreenshotStudioModel+Landscape.swift
//  Atlas
//

import Foundation

/// Make Screenshots for a Mac or Apple Vision Pro app (README-DS §34).
extension ScreenshotStudioModel {
    // MARK: - Looks

    /// The gallery template the plan uses; nil when it keeps the set's.
    private var pickedLook: TemplateStarter? {
        run?.plan.screenshotStyle == .templates ? shotTemplatePicks.first : nil
    }

    func landscapeLooks(on display: ScreenshotDisplayType) -> [LandscapeLook] {
        let template = screenshots.document?.template
        return LandscapeLook.looks(hasTemplate: template != nil, current: template?.starter, picked: pickedLook, on: display)
    }

    /// The look the plan uses: the set's, or the picked template.
    func chosenLook(on display: ScreenshotDisplayType) -> LandscapeLook? {
        let looks = landscapeLooks(on: display)
        guard let pickedLook else { return looks.first }
        return looks.first { $0.starter == pickedLook } ?? looks.first
    }

    func chooseLook(_ look: LandscapeLook) {
        switch look {
        case .current:
            setShotStyle(.keep)
        case let .starter(starter):
            updatePlan {
                $0.runChoice.shotStyle = .templates
                $0.runChoice.shotTemplates = [starter.title]
            }
        }
    }

    /// From all the templates: the set's own keeps its look as it is.
    func chooseLook(_ starter: TemplateStarter) {
        let current = screenshots.document?.template?.starter
        chooseLook(starter == current ? .current(current) : .starter(starter))
    }

    /// A new plan asks for the designer's own looks, which these three
    /// steps don't offer: it takes the first look instead. Without a
    /// design project Atlas makes it as its tile shows it, so there's no
    /// look to stop for.
    func prepareLandscapeLook(on display: ScreenshotDisplayType) {
        guard let plan = run?.plan, run?.stage == .plan, screenshots.document != nil else { return }
        let hasTemplate = screenshots.document?.template != nil
        let isReady = switch plan.screenshotStyle {
        case .keep: hasTemplate
        case .templates: plan.screenshotTemplates.count == 1 && pickedLook?.works(on: display) == true
        case .free: false
        }
        guard !isReady, let first = landscapeLooks(on: display).first else { return }
        chooseLook(first)
        guard designProject?.kind.usesDesignAI != true else { return }
        updatePlan {
            $0.assistantDesignsLooks = false
            $0.stopsToChoose = false
        }
    }

    // MARK: - Texts

    /// "5, the number you have now", "8"; the assistant's choice before the
    /// plan has screens.
    func screenCountText(_ plan: AutopilotPlan, client: String) -> String {
        let count = plan.screensPerLanguage
        guard count > 0 else {
            return String(localized: "\(client) picks the screens")
        }
        return count == screenshots.document?.slotCount
            ? String(localized: "\(count), the number you have now", comment: "kind:label · how many screenshots a run makes per language")
            : count.formatted()
    }

    /// "English, German, French, Dutch and 8 more"; with two Englishes,
    /// "English (U.S.), English (U.K.), German".
    static func languagesText(_ codes: [String], showing limit: Int = 4) -> String {
        let locales = codes.map { StoreLocaleCatalog.locale(code: $0) }
        let uses = Dictionary(grouping: locales.compactMap(\.?.shortName), by: \.self).mapValues(\.count)
        let names = zip(codes, locales).map { code, locale in
            guard let locale else { return code }
            return uses[locale.shortName, default: 0] > 1 ? locale.name : locale.shortName
        }
        guard names.count > limit + 1 else { return names.formatted(.list(type: .and)) }
        let shown = names.prefix(limit).joined(separator: ", ")
        return String(localized: "\(shown) and \(names.count - limit) more", comment: "kind:label · languages: \"English, German, French, Dutch and 8 more\"")
    }

    /// "Make 60 Screenshots".
    static func makeTitle(_ plan: AutopilotPlan) -> String {
        switch plan.screensPerLanguage * plan.localeCodes.count {
        case 0: String(localized: "Make Screenshots", comment: "kind:button")
        case 1: String(localized: "Make 1 Screenshot", comment: "kind:button")
        case let count: String(localized: "Make \(count) Screenshots", comment: "kind:button")
        }
    }

    /// "60 screenshots, about 6 minutes".
    func makeEstimate(_ run: AutopilotRun) -> String {
        let minutes = GuidedMakeSummary.minutes(run.plan, design: plannedDesignKind, kept: run.capturesKeptAtStart)
        let time = minutes == 1
            ? String(localized: "about 1 minute", comment: "kind:label · how long a run takes")
            : String(localized: "about \(minutes) minutes", comment: "kind:label · how long a run takes")
        let count = run.plan.screensPerLanguage * run.plan.localeCodes.count
        guard count > 0 else { return time.prefix(1).localizedUppercase + time.dropFirst() }
        return "\(GuidedMakeSummary.screenshots(count)), \(time)"
    }
}
