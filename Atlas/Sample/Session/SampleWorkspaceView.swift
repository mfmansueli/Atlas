//
//  SampleWorkspaceView.swift
//  Atlas
//

import SwiftUI

/// The Sample App in the main window: the same `MainView` as an account's,
/// over the sample's own services and stores, so every page, sheet and
/// push works and nothing leaves this Mac (README-DS §29).
struct SampleWorkspaceView: View {
    let workspace: SampleWorkspace
    /// The person's own plan: what the PRO marks follow.
    @Environment(ProGate.self) private var ownPlan: ProGate?

    var body: some View {
        MainView(
            services: workspace.services, selectedAppID: workspace.app.id, section: workspace.section, prefetchesSections: true,
            kept: workspace.window
        )
        .environment(workspace.changes)
        .environment(workspace.versions)
        .environment(workspace.history)
        .environment(workspace.push)
        .environment(workspace.pricingModes)
        .environment(workspace.suggestions)
        .environment(workspace.analytics)
        .environment(workspace.reviews)
        .environment(workspace.events)
        .environment(workspace.productPages)
        .environment(workspace.artwork)
        .environment(workspace.pageShots)
        .environment(workspace.release)
        .environment(workspace.pro)
        // Nothing of the sample outside the window: no menu bar, badge or
        // notification, and no checks of its own.
        .environment(nil as BackgroundWork?)
        .environment(\.isSampleApp, true)
        // Lumen isn't in App Store Connect, on the App Store or on the web.
        .environment(\.openURL, OpenURLAction { SampleGuide.stops($0) ? .handled : .systemAction })
        .environment(workspace.ads)
        .onAppear {
            SampleGuide.navigator = workspace.window.content?.navigator
            workspace.pro.ownPlan = ownPlan
        }
        .task {
            SampleGuide.navigator = workspace.window.content?.navigator
            guard let greeting = workspace.greeting else { return }
            workspace.greeting = nil
            workspace.window.content?.navigator.toast = greeting
        }
        // Started over: another sample, so another window.
        .id(workspace.id)
    }
}
