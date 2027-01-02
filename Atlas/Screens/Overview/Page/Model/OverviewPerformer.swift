//
//  OverviewPerformer.swift
//  Atlas
//

import AppKit

/// Carries out what the Overview's rows and buttons ask: here when it can
/// be done here, else in the section it belongs to.
@MainActor
struct OverviewPerformer {
    var app: StoreApp
    var navigator: WorkspaceNavigator
    var changes: ChangeQueue
    var suggestions: FieldSuggestionStore
    var analytics: AnalyticsStore?
    var workspace: MCPWorkspace?
    var release: ReleaseViewModel?
    var plan: GrowPlanCoordinator
    var sheets: OverviewSheets
    var fixed: OverviewFixedStore = .shared
    var putOffs: OverviewPutOffStore = .shared
    var results: [ResultEntry] = []
    /// The questions to ask, in order.
    var questions: () -> [OverviewQuestion] = { [] }
    /// The app's Store Page model, read when needed.
    var storePage: @MainActor () async -> StorePageViewModel?
    /// The App Review checks again, reading the app: what was fixed outside
    /// Atlas. What goes to Review & Push is followed without asking.
    var checkAgain: @MainActor () async -> Void = {}

    // MARK: - Rows

    func perform(_ action: OverviewRowAction) {
        switch action {
        case .answerQuestions: askQuestions()
        case let .editLink(link): sheets.link = OverviewLinkModel(fix: link)
        case let .destination(destination): perform(OverviewRowAction.effect(for: destination))
        case let .effect(effect): perform(effect)
        case let .planStep(id, action):
            if let step = plan.store.step(id, appID: app.id) { plan.perform(action, on: step) }
        case let .restore(id):
            if let entry = results.first(where: { $0.id == id }) { sheets.restoring = ResultRestorePlan(change: entry.change, appName: app.name) }
        case let .showChange(id): plan.changeApp.present(linkID: id)
        case let .submit(intent): navigator.openSubmit(intent)
        case .submitAgain: submitAgain()
        case .appStoreConnect: openAppStoreConnect()
        }
    }

    func perform(_ effect: NextUpEffect) {
        switch effect {
        case let .open(section, intent): navigator.open(section, intent: intent, appID: app.id)
        case .submitSheet: navigator.openVersion(submitting: true)
        case .reviewPush: navigator.openReview(on: .toPush)
        case let .finding(action, title):
            navigator.follow(action, origin: AnalyticsOrigin(appID: app.id, text: title, tab: .overview))
        case let .changeApp(id):
            if let finding = analytics?.findings(for: app.id).open.first(where: { $0.id == id }) {
                plan.changeApp.present(.finding(finding, app: app))
            }
        case let .acceptSuggestions(ids): Task { await accept(ids) }
        case let .copyPrimaryField(field, locales): Task { await copyPrimary(field, to: locales) }
        case let .fixWhatsNewVersion(old, new, locales, riskID):
            Task { await fixWhatsNew(from: old, to: new, locales: locales, riskID: riskID) }
        }
    }

    /// Not Now: gone for two weeks, or set aside in the plan.
    func putOff(_ row: OverviewRowContent) {
        let what: OverviewPutOff
        if case let .planStep(id, _) = row.detail?.action {
            what = .planStep(id, appID: app.id)
            plan.store.dismiss(id, appID: app.id)
        } else {
            what = .row(row.id, appID: app.id)
            putOffs.putOff(row.id, appID: app.id)
        }
        let text = String(localized: "Put off for 2 weeks.", comment: "kind:toast · Not Now on an Overview row")
        let planText = String(localized: "Taken out of the plan.", comment: "kind:toast · Not Now on a step of the grow plan")
        navigator.toast = if case .planStep = what {
            WorkspaceToast(message: ToastMessage(text: planText, canUndo: true), putOff: what)
        } else {
            WorkspaceToast(message: ToastMessage(text: text, canUndo: true), putOff: what)
        }
    }

    // MARK: - The version card's buttons

    func perform(_ action: OverviewVersionButton.Action) {
        switch action {
        case .answerQuestions: askQuestions()
        case let .submit(intent): navigator.openSubmit(intent)
        case .submitAgain: submitAgain()
        case let .release(action): release?.request(action)
        case .openAppStoreConnect: openAppStoreConnect()
        case let .showSampleAnswer(answer): Task { await release?.showSampleAnswer(answer) }
        case .pasteMessage: sheets.pastesMessage = true
        case .seeReviews: navigator.open(.reviews, appID: app.id)
        case .editNextVersion: navigator.open(.storePage, intent: .editNextVersion, appID: app.id)
        case .openXcode: Self.openXcode()
        case let .open(destination): perform(OverviewRowAction.effect(for: destination))
        }
    }

    private func askQuestions() {
        let questions = questions()
        guard !questions.isEmpty else {
            navigator.open(.appInformation, appID: app.id)
            return
        }
        guard let information = release?.appInformationModel() else { return }
        sheets.questions = OverviewQuestionsModel(appID: app.id, questions: questions) { answers in try await information.save(answers) }
    }

    /// A version Apple sent back goes again in its review while that's
    /// open, else in a new one.
    private func submitAgain() {
        let submission = release?.status?.submission
        navigator.openSubmit(submission?.hasUnresolvedIssues == true ? .inside(submission?.id) : .version)
    }

    private func openAppStoreConnect() {
        guard let url = release?.appStoreConnectURL, !SampleGuide.stops(url) else { return }
        NSWorkspace.shared.open(url)
    }

    private static func openXcode() {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.dt.Xcode") else {
            if let store = URL(string: "macappstore://apps.apple.com/app/id497799835") { NSWorkspace.shared.open(store) }
            return
        }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }
}
