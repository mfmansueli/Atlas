//
//  LicenseAgreementToolTests.swift
//  AtlasTests
//

#if DEBUG
import Foundation
import Testing
@testable import Atlas

/// `propose_license_agreement` on Lumen's sample, and `get_app_information`'s
/// `licenseAgreement`: an assistant's text waits until the person accepts
/// it, and what Apple wouldn't take is refused with why.
@MainActor
@Suite("propose_license_agreement")
struct LicenseAgreementToolTests {
    private let changes = ChangeQueue()
    private let id = "appInformation.\(DebugFixtures.AppID.lumen).general.licenseAgreement"

    private func context(_ license: CustomLicenseAgreement? = nil) -> MCPToolContext {
        var services = SampleAppInformationServices()
        services.lumenLicense = license
        return MCPToolContext(workspace: MCPTestFixtures.workspace(changes: changes, appInformation: services), clientName: "Claude Code")
    }

    private func propose(_ arguments: [String: JSONValue], over license: CustomLicenseAgreement? = nil) async throws -> JSONValue {
        let all = arguments.merging(["appId": "Lumen", "reason": "Lumen's site publishes its own terms."]) { old, _ in old }
        return try await ProposeLicenseAgreementTool().call(MCPToolArguments(all), in: context(license)).result
    }

    private func read(_ license: CustomLicenseAgreement? = nil, include: [JSONValue] = []) async throws -> JSONValue? {
        let arguments: [String: JSONValue] = ["appId": "Lumen", "include": .array(include)]
        return try await GetAppInformationTool().call(MCPToolArguments(arguments), in: context(license)).result["licenseAgreement"]
    }

    @Test func itWaitsUntilThePersonAccepts() async throws {
        let result = try await propose(["text": "Our terms.", "territories": ["US", "Brazil"]])
        #expect(result["status"] == "queued")
        let change = try #require(changes.change(id: result["changeId"]?.stringValue ?? ""))
        #expect(change.awaitingAcceptance != nil)
        #expect(change.source == .assistant(client: "Claude Code"))
        #expect(change.requests.first.flatMap(LicenseAgreementWriteDocument.init)?.territoryIDs == ["USA", "BRA"])
        #expect(try await propose(["text": "Our terms.", "territories": ["US", "Brazil"]])["status"] == "unchanged")
        #expect(try await propose(["useStandard": true])["status"] == "withdrawn")
        #expect(changes.changes.isEmpty)
    }

    @Test func onlyCountriesKeepTheText() async throws {
        let license = SampleAppInformationContent.license
        let result = try await propose(["territories": ["USA"]], over: license)
        #expect(result["status"] == "queued")
        let document = changes.changes.first?.requests.first.flatMap(LicenseAgreementWriteDocument.init)
        #expect(document?.text == nil)
        #expect(document?.territoryIDs == ["USA"])
    }

    @Test func backToApples() async throws {
        #expect(try await propose(["useStandard": true], over: SampleAppInformationContent.license)["status"] == "queued")
        #expect(changes.changes.first?.requests.map(\.method) == [.delete])
    }

    @Test(arguments: [
        ["text": "<p>Our terms.</p>"], [:], ["text": "Our terms.", "territories": ["Atlantis"]], ["text": "Our terms.", "territories": []],
        ["useStandard": true, "text": "Our terms."],
    ] as [[String: JSONValue]])
    func whatAppleWouldntTakeIsRefused(arguments: [String: JSONValue]) async throws {
        let result = try await propose(arguments)
        #expect(result["status"] == "refused")
        #expect(result["reason"]?.stringValue?.isEmpty == false)
        #expect(changes.changes.isEmpty)
    }

    @Test func thePersonsOwnIsLeftToThem() async throws {
        let builder = AppInformationChangeBuilder(
            appID: DebugFixtures.AppID.lumen, ids: AppInformationResourceIDs(appID: DebugFixtures.AppID.lumen, appInfoID: "")
        )
        try changes.upsert(#require(builder.licenseAgreementChange(from: .standard, to: SampleAppInformationContent.license, everywhere: 175)))
        #expect(try await propose(["text": "Our terms."])["status"] == "refused")
        #expect(changes.change(id: id)?.source == .you)
    }

    @Test func itsReadShortUnlessAsked() async throws {
        #expect(try await read()?["kind"] == "standard")
        let license = SampleAppInformationContent.license
        let short = try await read(license)
        #expect(short?["kind"] == "own")
        #expect(short?["text"] == nil)
        #expect(short?["excerpt"]?.stringValue?.isEmpty == false)
        #expect(short?["territories"] == ["CAN", "GBR", "USA"])
        #expect(try await read(license, include: ["licenseAgreement"])?["text"] == .string(license.text))
        await #expect(throws: (any Error).self) { try await read(include: ["password"]) }
    }

    @Test func itsInTheToolbox() {
        #expect(MCPToolbox.standard.toolNames.contains("propose_license_agreement"))
        #expect(ProposeLicenseAgreementTool().definition.proposalKind == .appInformation)
    }
}
#endif
