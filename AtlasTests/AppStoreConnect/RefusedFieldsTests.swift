//
//  RefusedFieldsTests.swift
//  AtlasTests
//

import Foundation
import Testing
@testable import Atlas

/// Which field Apple refused: `source.pointer` and `source.parameter` of
/// every error in the answer, in Atlas's words when it has some.
@Suite("Refused fields")
struct RefusedFieldsTests {
    private func error(_ status: Int = 409, _ errors: String) -> AppStoreConnectError {
        AppStoreConnectError(statusCode: status, body: Data(#"{"errors":[\#(errors)]}"#.utf8))
    }

    private func fields(_ error: AppStoreConnectError) -> [String] {
        switch error {
        case let .rejected(_, _, _, fields), let .server(_, _, _, fields): fields
        default: []
        }
    }

    // MARK: - Where it points

    @Test(arguments: [
        ("/data/attributes/contactPhone", "contactPhone"),
        ("/data/relationships/build", "build"),
        ("/included/0/attributes/locale", "locale"),
        ("/data/attributes/territorySchedules/0/publishStart", "territorySchedules"),
        ("/data", nil),
        ("/data/attributes", nil),
        ("", nil),
    ] as [(String, String?)])
    func aPointerNamesItsAttributeOrRelationship(pointer: String, field: String?) {
        #expect(AppStoreConnectErrorSource(pointer: pointer).field == field)
    }

    @Test(arguments: [("filter[vendorNumber]", "vendorNumber"), ("limit", "limit"), ("fields[apps]", "apps"), ("", nil)] as [(String, String?)])
    func aParameterNamesWhatIsInItsBrackets(parameter: String, field: String?) {
        #expect(AppStoreConnectErrorSource(parameter: parameter).field == field)
    }

    // MARK: - The whole answer

    @Test func everyErrorAndItsFieldAreKept() {
        let refused = error(409, #"""
        {"status":"409","code":"ENTITY_ERROR.ATTRIBUTE.INVALID","title":"T","detail":"The phone number is invalid.",
         "source":{"pointer":"/data/attributes/contactPhone"}},
        {"status":"409","code":"ENTITY_ERROR.ATTRIBUTE.REQUIRED","title":"T","detail":"A value is required.",
         "source":{"pointer":"/data/attributes/contactEmail"}},
        {"status":"409","code":"ENTITY_ERROR.ATTRIBUTE.REQUIRED","title":"T","detail":"A value is required.",
         "source":{"pointer":"/data/attributes/contactEmail"}}
        """#)
        #expect(fields(refused) == ["contactPhone", "contactEmail"])
        #expect(refused.pushFailureText == """
        ENTITY_ERROR.ATTRIBUTE.INVALID — The phone number is invalid.
        ENTITY_ERROR.ATTRIBUTE.REQUIRED — A value is required.
        """)
        let names = ["Phone", "Email"].formatted(.list(type: .and))
        #expect(AppleErrorCopy.appStoreConnectStep(for: refused) == "Apple refused \(names). See Details.")
    }

    /// Apple's text says "value is required" and only the pointer says of
    /// what: Details names it as Apple does.
    @Test func aFieldWithoutAWordIsNamedInDetails() {
        let refused = error(409, #"""
        {"status":"409","code":"ENTITY_ERROR.ATTRIBUTE.REQUIRED","detail":"A value is required.","source":{"pointer":"/data/attributes/usesIdfa"}}
        """#)
        #expect(refused.pushFailureText == "ENTITY_ERROR.ATTRIBUTE.REQUIRED — A value is required. (/data/attributes/usesIdfa)")
        #expect(AppleErrorCopy.appStoreConnectStep(for: refused) == "Apple refused the change. See Details.")
    }

    @Test func aFieldApplesTextNamesIsntSaidTwice() {
        let refused = error(400, #"""
        {"status":"400","code":"PARAMETER_ERROR.INVALID","detail":"'emaill' is not a valid filter.","source":{"parameter":"filter[emaill]"}}
        """#)
        #expect(refused.pushFailureText == "PARAMETER_ERROR.INVALID — 'emaill' is not a valid filter.")
        #expect(fields(refused) == ["emaill"])
    }

    @Test func manyErrorsAreCounted() {
        let errors = (1...9).map { #"{"status":"409","code":"C\#($0)","detail":"Reason \#($0)."}"# }.joined(separator: ",")
        let lines = error(409, errors).pushFailureText.components(separatedBy: "\n")
        #expect(lines.first == "C1 — Reason 1.")
        #expect(lines.count == 1 + AppStoreConnectError.reasonsShown + 1)
        #expect(lines.last == "and 2 more")
    }

    @Test func aSourceOfAnotherShapeKeepsTheError() {
        let refused = error(409, #"{"status":"409","code":"C","detail":"No.","source":"none"}"#)
        #expect(refused == .rejected(statusCode: 409, code: "C", detail: "No."))
    }

    // MARK: - Words

    @Test func theFieldsAreSaidOnceInApplesOrder() {
        #expect(RefusedFieldName.list(of: ["keywords", "unknown", "keywords"]) == "Keywords")
        #expect(RefusedFieldName.list(of: ["fileName", "fileSize"]) == "File")
        #expect(RefusedFieldName.list(of: ["unknown"]) == nil)
        #expect(RefusedFieldName.list(of: []) == nil)
    }
}
