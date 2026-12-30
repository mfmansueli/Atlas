//
//  OverviewRowAction+Destination.swift
//  Atlas
//

import Foundation

extension OverviewRowAction {
    /// Where the menu bar opens Atlas for it: the place, never the change
    /// itself.
    func destination(appID: StoreApp.ID) -> BackgroundDestination {
        switch self {
        case let .effect(effect): effect.destination(appID: appID)
        case let .destination(destination): Self.effect(for: destination).destination(appID: appID)
        case .submitAgain, .submit: .version(appID: appID)
        case .answerQuestions, .editLink, .planStep, .restore, .showChange, .appStoreConnect: .section(.overview, appID: appID)
        }
    }

    /// A blocker's place, as the lower list and the menu bar open it.
    static func effect(for destination: SubmissionBlocker.Destination) -> NextUpEffect {
        switch destination {
        case .submitSheet: .submitSheet
        case let .section(section, intent): .open(section, intent)
        case .reviewPush: .reviewPush
        }
    }
}
