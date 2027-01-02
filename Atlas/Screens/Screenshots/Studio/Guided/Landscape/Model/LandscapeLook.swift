//
//  LandscapeLook.swift
//  Atlas
//

import Foundation

/// One of the three looks Make Screenshots offers on a landscape screen:
/// the one the set has, or a gallery template.
enum LandscapeLook: Hashable, Identifiable, Sendable {
    /// The set's template; its starter is nil for one made by hand or by a
    /// design AI.
    case current(TemplateStarter?)
    case starter(TemplateStarter)

    var id: String {
        switch self {
        case .current: "current"
        case let .starter(starter): starter.rawValue
        }
    }

    var starter: TemplateStarter? {
        switch self {
        case let .current(starter): starter
        case let .starter(starter): starter
        }
    }

    var title: String {
        starter?.windowTitle ?? String(localized: "Your design", comment: "kind:label · the look a set has, when it isn't a gallery template")
    }

    /// The few words under the name.
    func line(on display: ScreenshotDisplayType) -> String {
        switch self {
        case .current: String(localized: "The look you have now", comment: "kind:description · a screenshot look, a few words")
        case let .starter(starter): starter.windowLook(on: display)
        }
    }

    /// Three looks: the set's (or Caption above window before it has one),
    /// then two that differ most from it. `picked`, chosen among all the
    /// templates, takes the third place when it isn't one of them.
    static func looks(hasTemplate: Bool, current: TemplateStarter?, picked: TemplateStarter?, on display: ScreenshotDisplayType) -> [LandscapeLook] {
        let first: LandscapeLook = hasTemplate ? .current(current) : .starter(.above)
        let contrasting: [TemplateStarter] = display == .visionPro ? [.boldStack, .spotlight] : [.boldStack, .cinema]
        let rest = TemplateStarter.starters(on: display).filter { !contrasting.contains($0) }
        var others = Array((contrasting + rest).filter { $0 != first.starter }.prefix(2))
        if let picked, picked != first.starter, !others.contains(picked) { others[others.count - 1] = picked }
        return [first] + others.map(LandscapeLook.starter)
    }
}
