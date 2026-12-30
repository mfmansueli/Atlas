//
//  AppInformationViewModelTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// The section's view model on the sample services (canned data, notes and
/// the demo password in memory): loading, edits queuing changes, an
/// assistant's answers, the Keychain password and export answers.
@MainActor
@Suite("AppInformationViewModel")
struct AppInformationViewModelTests {
    private let queue = ChangeQueue()
    private let app = StoreApp(id: DebugFixtures.AppID.lumen, name: "Lumen Journal", bundleID: "dev.example.lumen", sku: nil, primaryLocale: "en-US")

    private func loaded(_ services: SampleAppInformationServices = SampleAppInformationServices()) async -> AppInformationViewModel {
        let viewModel = AppInformationViewModel(app: app, services: services, queue: queue)
        await viewModel.load()
        return viewModel
    }

    @Test func loadsThePagesAndTheirStatuses() async {
        let vm = await loaded()
        #expect(vm.isLoaded)
        #expect(vm.content?.version?.versionString == "1.4")
        #expect(vm.status(for: .general) == "Lifestyle · Health & Fitness")
        #expect(vm.status(for: .accessibility) == "1 published · 1 not declared")
        #expect(vm.status(for: .appReview) == "Complete")
        #expect(vm.status(for: .exportCompliance) == "Exempt")
        #expect(vm.status(for: .appPrivacy) == "Out of date with App Store Connect")
    }

    @Test func aFailedLoadSaysWhyAndKeepsNothing() async {
        let vm = await loaded(SampleAppInformationServices(error: .server(statusCode: 500, detail: nil)))
        #expect(!vm.isLoaded)
        #expect(vm.errorMessage != nil)
    }

    @Test func anEditQueuesAChangeAndUndoingItDiscardsIt() async throws {
        let vm = await loaded()
        vm.setCopyright("© 2027 Northpier Studio")
        let change = try #require(queue.changes.first)
        #expect(change.newValue == "© 2027 Northpier Studio")
        #expect(vm.general?.copyright == "© 2027 Northpier Studio")
        #expect(vm.hasPendingChanges(on: .general))

        vm.setCopyright("© 2026 Northpier Studio")
        #expect(queue.changes.isEmpty)
        #expect(!vm.hasPendingChanges(on: .general))
    }

    private func services(_ phase: SampleReleasePhase) -> SampleAppInformationServices {
        var services = SampleAppInformationServices()
        services.releaseState = SampleReleaseState(phase)
        return services
    }

    /// Nothing after 1.3 yet: the pages write 1.4, which the first change
    /// starts.
    @Test func aLiveAppsPagesWriteTheNextVersion() async {
        let vm = await loaded(services(.notStarted))
        #expect(vm.versionContext?.stage == .notStarted)
        #expect(vm.content?.version?.versionString == "1.4")
        vm.setCopyright("© 2027 Northpier Studio")
        #expect(vm.versionContext?.stage == .writing)
        #expect(queue.draft(for: app.id, platform: "IOS")?.version.versionString == "1.4")
    }

    @Test func yourAnswerReplacesAnAssistantsAndConfirmingUnblocksIt() async throws {
        let vm = await loaded()
        let assistant = DebugAppInformationChanges.assistantAgeAnswers(confirmed: [])
        queue.upsert(contentsOf: assistant)
        #expect(vm.assistantAnswers.count == 7)
        #expect(vm.assistantBanner?.text == "answered 7 questions from the project · 7 not confirmed yet")
        #expect(vm.ratingPreview?.calculated == .ninePlus)
        #expect(vm.ratingChanges)

        vm.confirmAnswer(.wellness, true)
        let wellness = try #require(queue.change(id: vm.builder.changeID(.ageRating, "wellness")))
        #expect(wellness.blockedReason == nil)
        #expect(wellness.source.isAssistant)

        vm.setAnswer(.affirmative, for: .advertising)
        let advertising = try #require(queue.change(id: vm.builder.changeID(.ageRating, "advertising")))
        #expect(advertising.source == .you)
        #expect(vm.assistantAnswers[.advertising] == nil)

        vm.rejectAnswer(.messaging)
        #expect(queue.change(id: vm.builder.changeID(.ageRating, "messaging")) == nil)
        #expect(vm.evidence(for: .messaging) == nil)
    }

    @Test func confirmAllConfirmsEveryAssistantAnswerAsProposed() async throws {
        let vm = await loaded()
        queue.upsert(contentsOf: DebugAppInformationChanges.assistantAgeAnswers(confirmed: [.wellness]))
        let proposed = try #require(vm.ageRating?.answers)
        #expect(vm.assistantBanner?.unconfirmed == 6)

        vm.confirmAllAnswers()

        #expect(vm.assistantAnswers.count == 7)
        let allConfirmed = vm.assistantAnswers.values.allSatisfy(\.confirmed)
        #expect(allConfirmed)
        #expect(vm.assistantAnswers.values.allSatisfy { $0.client == "Claude Code" })
        #expect(vm.assistantBanner?.unconfirmed == 0)
        #expect(vm.assistantBanner?.text == "answered 7 questions from the project · all confirmed")
        // Nothing was answered differently, and every answer can be pushed.
        #expect(vm.ageRating?.answers == proposed)
        let ageChanges = queue.changes.filter { $0.id.hasPrefix(vm.builder.changeID(.ageRating, "")) }
        #expect(ageChanges.count == 7)
        #expect(ageChanges.allSatisfy { $0.blockedReason == nil && $0.source.isAssistant })
    }

    @Test func theOverrideKeepsItsReasonOnThisMac() async throws {
        let vm = await loaded()
        vm.setOverrideOn(true)
        let blocked = try #require(queue.change(id: vm.builder.changeID(.ageRating, "override")))
        #expect(blocked.blockedReason != nil)
        vm.setOverrideReason("Reflections can touch on grief.")
        #expect(vm.notes.overrideReason == "Reflections can touch on grief.")
        #expect(vm.services.notes.notes(for: app.id).overrideReason == "Reflections can touch on grief.")
        #expect(queue.change(id: vm.builder.changeID(.ageRating, "override"))?.blockedReason == nil)
        #expect(vm.ageRating?.override == .ninePlus)
    }

    @Test func thePasswordGoesToTheSecretStoreNeverTheQueue() async throws {
        let vm = await loaded()
        vm.setSignInRequired(true)
        vm.setReviewText("review@northpier.dev", for: .userName)
        vm.setReviewText("sandbox-2026", for: .password)
        #expect(try vm.services.secrets.secret(named: vm.builder.passwordSecretName) == "sandbox-2026")
        #expect(vm.review?.password == "sandbox-2026")
        let encoded = try String(data: JSONEncoder().encode(queue.changes), encoding: .utf8)
        #expect(encoded?.contains("sandbox-2026") == false)
        #expect(queue.changes.count == 3)
    }

    @Test func exportAnswersStayHereAndOnlyTheFlagIsQueued() async throws {
        let vm = await loaded()
        vm.setExportAnswer(false, for: .isExempt)
        #expect(vm.notes.exportAnswers?[.isExempt] == false)
        let change = try #require(queue.change(id: vm.builder.encryptionChangeID))
        #expect(change.requests.first?.path == "/v1/builds/\(SampleAppInformationContent.buildID)")
        #expect(vm.exportAnswers?.status == "Docs needed")

        vm.rejectExportEvidence()
        #expect(vm.notes.exportEvidence == nil)
        #expect(vm.notes.exportAnswers == nil)
        #expect(queue.changes.isEmpty)
    }
}
#endif
