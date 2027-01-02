//
//  LandscapeSetupStep.swift
//  Atlas
//

import Foundation

/// Make Screenshots for a Mac or Apple Vision Pro app, in three steps
/// (README-DS §34): what, which screens, and how they look.
enum LandscapeSetupStep: Int, CaseIterable, Hashable, Sendable {
    case make
    case captures
    case look

    init(_ step: GuidedStep) {
        self = switch step {
        case .plan: .captures
        case .look: .look
        default: .make
        }
    }

    /// The setup step that shows it.
    var guidedStep: GuidedStep {
        switch self {
        case .make: .make
        case .captures: .plan
        case .look: .look
        }
    }

    var title: String {
        switch self {
        case .make: String(localized: "What to Make", comment: "kind:progress-step · Make Screenshots, step 1 of 3")
        case .captures: String(localized: "Captures", comment: "kind:progress-step · Make Screenshots, step 2 of 3")
        case .look: String(localized: "Look", comment: "kind:progress-step · Make Screenshots, step 3 of 3")
        }
    }

    /// 1 to 3.
    var number: Int { rawValue + 1 }

    var next: LandscapeSetupStep? { Self(rawValue: rawValue + 1) }
    var previous: LandscapeSetupStep? { Self(rawValue: rawValue - 1) }

    /// "Step 1 of 3, What to Make, current".
    func accessibilityLabel(current: LandscapeSetupStep) -> String {
        let step = String(localized: "Step \(number) of \(Self.allCases.count), \(title)", comment: "kind:accessibility-label · \"Step 1 of 3, What to Make\"")
        return self == current ? String(localized: "\(step), current", comment: "kind:accessibility-label · the step the person is on") : step
    }
}
