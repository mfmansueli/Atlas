//
//  AutopilotBarPlanSlot.swift
//  Atlas
//

import SwiftUI

/// The open Autopilot bar's grow plan (board 99): the compact card while
/// the app's plan waits for the person, nothing otherwise.
struct AutopilotBarPlanSlot: View {
    let appID: StoreApp.ID
    let appName: String
    let onShow: () -> Void

    private var store: GrowPlanStore { .shared }

    var body: some View {
        if let plan = store.plan(for: appID), !plan.isDismissed, !plan.isPartlyDecided {
            AutopilotBarPlanCard(
                plan: plan, appName: appName, onShow: onShow,
                onDismiss: { store.dismissPlan(appID: appID) },
                onAccept: { store.acceptAll(appID: appID) }
            )
        }
    }
}
