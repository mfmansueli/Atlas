//
//  OverviewPutOff.swift
//  Atlas
//

import Foundation

/// What "Not Now" put off, so the toast's Undo can bring it back.
enum OverviewPutOff: Hashable, Sendable {
    case row(OverviewRowContent.ID, appID: StoreApp.ID)
    /// A step of the grow plan, set aside in the plan itself.
    case planStep(GrowPlanStep.ID, appID: StoreApp.ID)
}
