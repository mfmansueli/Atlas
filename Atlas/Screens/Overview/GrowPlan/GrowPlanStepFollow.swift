//
//  GrowPlanStepFollow.swift
//  Atlas
//

import Foundation

/// What an accepted grow plan step is waiting on (board 99, partial): its
/// change to the app's code in Xcode (on a branch, waiting for a build), the
/// build that includes it, or its texts in Review & Push.
enum GrowPlanStepFollow: Hashable {
    /// The change is on its branch; Atlas waits for a build.
    case inXcode(ChangeAppLink)
    /// A build with the change arrived.
    case buildReady(ChangeAppLink)
    /// The step's section has changes in Review & Push.
    case notPushed

    /// For an accepted step: its change in the app's code, else changes
    /// waiting in its section.
    static func make(_ step: GrowPlanStep, link: ChangeAppLink?, waitingInSection: Bool) -> GrowPlanStepFollow? {
        guard step.decision == .accepted else { return nil }
        if let link {
            switch link.phase {
            case .changed, .waitingForBuild: return .inXcode(link)
            case .buildReady: return .buildReady(link)
            case .running, .failed, .stopped: break
            }
        }
        return waitingInSection ? .notPushed : nil
    }

    /// The step's change to the app's code, which Open shows.
    var isChange: Bool {
        switch self {
        case .inXcode, .buildReady: true
        case .notPushed: false
        }
    }

    var pillText: String {
        switch self {
        case .inXcode: String(localized: "In Xcode", comment: "kind:pill · a grow plan step whose fix is on a branch")
        case .buildReady: String(localized: "Ready", comment: "kind:pill · a grow plan step whose build arrived")
        case .notPushed: String(localized: "Not pushed", comment: "kind:pill · a grow plan step waiting in Review & Push")
        }
    }

    /// “Fix on branch atlas/free-week · waiting for a build”.
    var note: String? {
        switch self {
        case let .inXcode(link):
            String(localized: "Fix on branch \(link.branch) · waiting for a build", comment: "kind:hint · a grow plan step")
        case let .buildReady(link):
            link.followTitle
        case .notPushed:
            nil
        }
    }

    var noteSystemImage: String {
        switch self {
        case .inXcode: "clock"
        case .buildReady: "checkmark.circle"
        case .notPushed: "info.circle"
        }
    }
}
