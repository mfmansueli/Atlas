//
//  SampleWindow.swift
//  Atlas
//

/// What Settings and the paywall do about the sample, which shows in the
/// main window: it comes to the front.
@MainActor
enum SampleWindow {
    static func connect(_ sample: SampleSession) {
        sample.connectAccount()
        AtlasLifecycle.shared.showMainWindow()
    }

    static func leave(_ sample: SampleSession) {
        sample.close()
        AtlasLifecycle.shared.showMainWindow()
    }
}
