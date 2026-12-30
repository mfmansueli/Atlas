//
//  SetupDebugScenes.swift
//  Atlas
//

#if DEBUG
import SwiftUI

/// Board 113's DEBUG scenes (`-AtlasDebugScene <id>`): Connect with a team
/// key or your own, what an own key can't do, who writes the suggestions,
/// and a page an own key can't read.
///
/// - `co-key`, `co-keyok`: a team key found in Downloads, and used.
/// - `co-mine`, `co-mineok`: your own key found, and used: no Issuer ID.
///   `co-mineno`: none in Downloads, where to make one.
/// - `co-mine-401`: Apple refused the own key.
/// - `co-limits`: "Connected with your own key".
/// - `co-pick` (Claude Code found), `co-api`, `co-api-err` (the provider
///   refused the key), `co-apple`, `co-noai`, `co-aioff`, `co-load`: step 2
///   by who is chosen and the state of Apple's model.
/// - `co-an`: Analytics → Subscriptions with your own key; `co-refused`:
///   a page Apple refused it; `co-readonly`: a page whose change it
///   refused.
enum SetupDebugScenes {
    static let ids = [
        "co-key", "co-keyok", "co-mine", "co-mineok", "co-mineno", "co-mine-401", "co-limits", "co-pick", "co-api", "co-api-err", "co-apple",
        "co-noai", "co-aioff", "co-load", "co-an", "co-refused", "co-readonly", "co-readonly-sp",
    ]

    /// An own key's file and ID, as Apple names them.
    static let ownKey = ImportedPrivateKey(fileName: "AuthKey_7QH2M4XKZP.p8", pem: DebugFixtures.privateKey.pem)
    static let ownKeyID = "7QH2M4XKZP"

    static var ownCredentials: AppStoreConnectCredentials {
        AppStoreConnectCredentials(
            issuerID: "", keyID: ownKeyID, privateKeyPEM: DebugFixtures.privateKey.pem, teamName: DebugFixtures.northpier.name, kind: .individual
        )
    }

    static let ownCheck = KeyAccessCheck(appCount: 6, milliseconds: 182, salesAccess: .notAllowed, date: .now)

    @MainActor
    static func view(for id: String) -> AnyView? {
        guard ids.contains(id) else { return nil }
        switch id {
        case "co-an":
            AnalyticsDebugLaunch.pending = AnalyticsDebugLaunch(tab: .subscriptions)
            return AnyView(DebugMainScene(
                section: .analytics, analytics: SampleAnalyticsData.store(vendorNumber: "", hasSales: false), keyInUse: ownCredentials
            ))
        case "co-refused":
            refuse(isRead: true, path: "/v1/nominations")
            return AnyView(DebugMainScene(section: .nominations, keyInUse: ownCredentials))
        case "co-readonly-sp":
            refuse(isRead: false, path: "/v1/appStoreVersionLocalizations")
            return AnyView(DebugMainScene(section: .storePage, keyInUse: ownCredentials))
        case "co-readonly":
            refuse(isRead: false, path: "/v1/subscriptionPrices")
            return AnyView(DebugMainScene(section: .subscriptionPricing, keyInUse: ownCredentials))
        default:
            return AnyView(Flow(id: id))
        }
    }

    @MainActor
    private static func refuse(isRead: Bool, path: String) {
        OwnKeyRefusals.shared.note(isRefused: true, isAccepted: false, isRead: isRead, path: path, keyID: ownKeyID)
    }

    static func stage(for id: String) -> WelcomeStage {
        switch id {
        case "co-limits": .limits(ownCheck)
        case _ where writer(for: id) != nil: .writer
        default: .connect
        }
    }

    /// Who is chosen when step 2 opens.
    static func writer(for id: String) -> SuggestionWriter? {
        switch id {
        case "co-pick", "co-noai", "co-aioff": .assistant
        case "co-api", "co-api-err": .apiKey
        case "co-apple", "co-load": .apple
        default: nil
        }
    }

    @MainActor
    static func connectModel(for id: String, onConnect: @escaping (AppStoreConnectCredentials, KeyAccessCheck) throws -> Void) -> ConnectViewModel {
        let isOwn = id.hasPrefix("co-mine") || id == "co-limits"
        let checker = DebugKeyChecker(error: id == "co-mine-401" ? AppStoreConnectError.unauthorized : nil)
        let model = ConnectViewModel(checker: checker, keyKind: isOwn ? .individual : .team, onConnect: onConnect)
        guard id != "co-mineno" else {
            model.offer(.missing)
            return model
        }
        let downloaded = Calendar.current.date(bySettingHour: 10, minute: 12, second: 0, of: .now)
        model.offer(.found(FoundKeyFile(key: isOwn ? ownKey : DebugFixtures.privateKey, downloadedAt: downloaded)))
        if ["co-keyok", "co-mineok", "co-mine-401"].contains(id) { model.useFoundKey() }
        if id == "co-keyok" { model.issuerID = DebugFixtures.issuerID }
        return model
    }

    /// The first run from the scene's step; a key connects, the choice is
    /// kept in the scene's own memory, then the first sync runs.
    private struct Flow: View {
        let id: String
        @State private var isFinished = false
        @State private var model: ConnectViewModel
        @State private var writer: WriterStepModel

        init(id: String) {
            self.id = id
            _model = State(initialValue: SetupDebugScenes.connectModel(for: id) { _, _ in })
            let secrets = InMemorySecretStore()
            let translation = TranslationPreferences(secrets: secrets)
            let keyAssistant = KeyAssistantController(service: DebugKeyAssistantService(), secrets: secrets, defaults: nil, translation: translation)
            let writer = WriterStepModel(
                foundAssistant: ConnectableAssistant.claudeCode.title,
                apple: .shared, translation: translation, keyAssistant: keyAssistant
            )
            if let choice = SetupDebugScenes.writer(for: id) { writer.selection = choice }
            if id == "co-api-err" { writer.key = "sk-ant-api03-wrong-key-0000" }
            _writer = State(initialValue: writer)
        }

        var body: some View {
            if isFinished {
                DebugMainScene(isFirstSync: true)
            } else {
                WelcomeFlowView(
                    checker: DebugKeyChecker(), stage: SetupDebugScenes.stage(for: id), viewModel: model, writer: writer,
                    onConnect: { _, _ in }, onFinish: { isFinished = true }
                )
                .task {
                    if id == "co-api-err" { _ = await writer.finish() }
                    if id == "co-mine-401" { await model.connect() }
                }
            }
        }
    }
}
#endif
