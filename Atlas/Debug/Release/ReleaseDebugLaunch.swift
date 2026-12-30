//
//  ReleaseDebugLaunch.swift
//  Atlas
//

#if DEBUG
import Foundation

/// What a DEBUG scene does with the release once it's read: the choices of
/// the Submit sheet, and the sheet itself on one of its pages.
struct ReleaseDebugLaunch {
    /// Taken by the main window when the selected app's status has loaded.
    @MainActor static var pending: ReleaseDebugLaunch?
    /// Taken by the Submit sheet once it has read its list.
    @MainActor static var pendingActions: [SubmitAction] = []

    /// The Submit sheet, on this.
    var opens: SubmitIntent?
    /// Pressed in it, in order: a page of the sheet is one button away.
    var sheetActions: [SubmitAction] = []
    /// The encryption question, answered in Export Compliance.
    var encryption: EncryptionAnswer?
    var timing: ReleaseTiming.Kind?
    /// The build chosen instead of the attached one.
    var buildID: ReleaseBuild.ID?
    /// The review that was just sent.
    var sentReviewID: VersionSubmission.ID?
    var message: String?
    var now = SampleReleaseData.today

    /// Once the selected app's version is read: the scene's choices, and
    /// its Submit sheet.
    @MainActor
    static func applyPending(to model: ReleaseViewModel, navigator: WorkspaceNavigator) {
        guard let launch = pending, model.status != nil else { return }
        pending = nil
        launch.apply(to: model)
        pendingActions = launch.sheetActions
        if let intent = launch.opens { navigator.openSubmit(intent) }
    }

    @MainActor
    func apply(to model: ReleaseViewModel) {
        model.now = { [now] in now }
        if let timing { model.options.timing = timing }
        if let buildID { model.options.buildID = buildID }
        if let sentReviewID { model.justSentID = sentReviewID }
        if let message { model.onMessage(message) }
    }

    @MainActor
    static func performPending(on model: SubmitSheetModel) async {
        let actions = pendingActions
        pendingActions = []
        for action in actions { await model.perform(action) }
    }
}
#endif
