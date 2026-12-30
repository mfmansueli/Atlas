//
//  SampleGuide.swift
//  Atlas
//

import Foundation

/// What the Sample App says instead of doing it: writing new suggestions,
/// making screenshots and opening Apple's websites need the person's own
/// app. Every `stops` is false outside the sample, so callers go on.
@MainActor
enum SampleGuide {
    /// The sample window's: its toast and its sheet.
    weak static var navigator: WorkspaceNavigator?

    // MARK: - Assistants

    /// Asking an assistant for `purpose` about the sample's app.
    static func stops(_ purpose: ClaudeCodeRunPurpose, appID: StoreApp.ID = SampleApps.AppID.lumen) -> Bool {
        guard SampleStage.isOpen, appID == SampleApps.AppID.lumen else { return false }
        if let need = need(for: purpose) { show(need) } else { sayNeedsAssistant() }
        return true
    }

    /// One of the Autopilot bar's actions; the ones that only open a page
    /// go on.
    static func stops(_ action: WorkspaceAutopilotAction) -> Bool {
        guard SampleStage.isOpen else { return false }
        switch action {
        case .makeScreenshots, .makeAppPreview, .makeArtwork, .recaptureSome, .makePageScreenshots, .makeEventArtwork, .makeReviewScreenshots:
            show(.screenshots)
        case .replyAutomatically, .checkPrivacy: return false
        default: sayNeedsAssistant()
        }
        return true
    }

    /// Writing or asking anything new.
    static func stopsWriting() -> Bool {
        guard SampleStage.isOpen else { return false }
        sayNeedsAssistant()
        return true
    }

    static func stops(_ need: SampleNeed) -> Bool {
        guard SampleStage.isOpen else { return false }
        show(need)
        return true
    }

    /// Any button that makes pictures: the sheet with the ones Autopilot
    /// made earlier. From a sheet, `leave` closes it first, since one
    /// sheet can't open over another.
    static func stopsPictures(leave: (() -> Void)? = nil) -> Bool {
        guard let leave else { return stops(.screenshots) }
        guard SampleStage.isOpen else { return false }
        leave()
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            show(.screenshots)
        }
        return true
    }

    private static func need(for purpose: ClaudeCodeRunPurpose) -> SampleNeed? {
        switch purpose {
        case .autopilot, .eventArtwork, .eventArtworkConcepts, .pageScreenshots, .pageLooks, .pageCaptures, .reviewScreenshots, .promotedPicture:
            .screenshots
        case .changeApp, .deepLinkWork, .encryptionKey: .code
        default: nil
        }
    }

    // MARK: - Links

    /// A page of App Store Connect, the App Store or Lumen's own, which
    /// don't exist.
    static func stops(_ url: URL) -> Bool {
        guard SampleStage.isOpen else { return false }
        let host = url.host() ?? ""
        if host == "appstoreconnect.apple.com" {
            say(SampleText.notInConnect(SampleApps.shortName))
        } else if host == "apps.apple.com" || host == "itunes.apple.com" {
            say(SampleText.notOnTheStore(SampleApps.shortName))
        } else if SampleApps.isMadeUp(url) {
            say(SampleText.noWebsite(SampleApps.shortName))
        } else {
            return false
        }
        return true
    }

    // MARK: - Saying it

    /// Says `text` in the sample's window; false outside the sample.
    @discardableResult
    static func say(_ text: String) -> Bool {
        guard SampleStage.isOpen else { return false }
        navigator?.toast = WorkspaceToast(message: ToastMessage(text: text))
        return true
    }

    private static func sayNeedsAssistant() {
        navigator?.toast = WorkspaceToast(
            message: ToastMessage(text: SampleText.needsAssistant, actionTitle: SampleText.assistantsButton), action: .openAssistantSettings
        )
    }

    private static func show(_ need: SampleNeed) {
        navigator?.toast = nil
        navigator?.sampleNeed = need
    }
}
