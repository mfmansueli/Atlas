//
//  WriterStepModelTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// "Who writes your suggestions?": what's chosen when it opens, and what
/// Continue keeps.
@MainActor
@Suite("Writer step")
struct WriterStepModelTests {
    private let translation: TranslationPreferences
    private let keyAssistant: KeyAssistantController

    init() {
        let secrets = InMemorySecretStore()
        translation = TranslationPreferences(defaults: nil, secrets: secrets)
        keyAssistant = KeyAssistantController(
            service: StubKeyAssistantService(rejectedKeys: ["sk-wrong"]), secrets: secrets, defaults: nil
        )
    }

    private func model(assistant: String? = nil, apple: AppleModelState = .ready) -> WriterStepModel {
        let center = AppleModelCenter(model: DebugAppleTextModel(state: apple))
        return WriterStepModel(foundAssistant: assistant, apple: center, translation: translation, keyAssistant: keyAssistant)
    }

    @Test func theFirstOneFoundIsChosen() {
        #expect(WriterStepModel.first(foundAssistant: "Claude Code", hasKey: true, apple: .ready) == .assistant)
        #expect(WriterStepModel.first(foundAssistant: nil, hasKey: true, apple: .ready) == .apiKey)
        // Apple only when nothing else is there.
        #expect(WriterStepModel.first(foundAssistant: nil, hasKey: false, apple: .ready) == .apple)
        #expect(WriterStepModel.first(foundAssistant: nil, hasKey: false, apple: .gettingReady) == .apple)
        for state in [AppleModelState.off, .unsupported, .unavailable] {
            #expect(WriterStepModel.first(foundAssistant: nil, hasKey: false, apple: state) == .assistant)
        }
    }

    @Test func theFoundAssistantIsNamed() {
        #expect(model(assistant: "Claude Code").assistantBadge == "Claude Code found")
        #expect(model().assistantBadge == nil)
    }

    @Test func appleIsKeptAsTheWriter() async {
        let model = model()
        #expect(model.selection == .apple)
        #expect(!model.apple.isChosen, "Nothing is chosen until Continue")
        #expect(await model.finish())
        #expect(model.apple.isChosen)
        #expect(translation.provider == .appleTranslation)
    }

    @Test func aMacThatCantRunItCantContinueWithIt() {
        let model = model(apple: .off)
        model.selection = .apple
        #expect(!model.canContinue)
    }

    @Test func aKeyIsCheckedAndSavedFirst() async {
        let model = model()
        model.selection = .apiKey
        #expect(!model.canContinue)
        model.key = " sk-ant-api03-test-key-4f2Q "
        #expect(await model.finish())
        #expect(keyAssistant.isReady)
        #expect(translation.provider == .aiProvider)
        #expect(!model.apple.isChosen)
        #expect(model.key.isEmpty)
    }

    @Test func aRefusedKeyStaysOnTheStep() async {
        let model = model()
        model.selection = .apiKey
        model.key = "sk-wrong"
        #expect(await model.finish() == false)
        #expect(model.errorText != nil)
        #expect(!keyAssistant.isReady)
        #expect(translation.provider == .appleTranslation)
        model.key = "sk-other"
        #expect(model.errorText == nil, "Typing again clears the answer")
    }
}
