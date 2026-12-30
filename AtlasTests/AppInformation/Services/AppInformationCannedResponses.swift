//
//  AppInformationCannedResponses.swift
//  AtlasTests
//

import Foundation
@testable import Atlas

/// App Store Connect's JSON for App Information's reads, in the order the
/// live loaders ask for it.
enum AppInformationCannedResponses {
    static func page(_ resources: [String]) -> CannedHTTPResponse {
        CannedHTTPResponse(body: #"{"data":[\#(resources.joined(separator: ","))]}"#)
    }

    static func single(_ resource: String) -> CannedHTTPResponse {
        CannedHTTPResponse(body: #"{"data":\#(resource)}"#)
    }

    static let notFound = CannedHTTPResponse(
        statusCode: 404,
        body: #"{"errors":[{"status":"404","code":"NOT_FOUND","title":"Not found","detail":"There is no resource."}]}"#
    )

    static func version(_ id: String, _ versionString: String, state: String, platform: String = "IOS", created: String = "2026-10-01T10:00:00Z") -> String {
        #"""
        {"type":"appStoreVersions","id":"\#(id)","attributes":{"versionString":"\#(versionString)","platform":"\#(platform)",\#
        "appVersionState":"\#(state)","createdDate":"\#(created)","copyright":"© 2026 Northpier Studio","releaseType":"AFTER_APPROVAL"}}
        """#
    }

    static let versions = page([
        version("v14", "1.4", state: "PREPARE_FOR_SUBMISSION", created: "2026-10-01T10:00:00Z"),
        version("v13", "1.3", state: "READY_FOR_DISTRIBUTION", created: "2026-08-01T10:00:00Z"),
    ])

    /// Lumen's versions with its first visionOS version, not live yet.
    static let versionsWithVision = page([
        version("v14", "1.4", state: "PREPARE_FOR_SUBMISSION", created: "2026-10-01T10:00:00Z"),
        version("v13", "1.3", state: "READY_FOR_DISTRIBUTION", created: "2026-08-01T10:00:00Z"),
        version("vv14", "1.4", state: "PREPARE_FOR_SUBMISSION", platform: "VISION_OS", created: "2026-10-02T10:00:00Z"),
    ])

    static let appInfos = page([
        #"{"type":"appInfos","id":"info-live","attributes":{"state":"READY_FOR_DISTRIBUTION"}}"#,
        #"{"type":"appInfos","id":"info-next","attributes":{"state":"PREPARE_FOR_SUBMISSION"}}"#,
    ])

    static let appInfoDetail = single(#"""
    {"type":"appInfos","id":"info-next","attributes":{"appStoreAgeRating":"NINE_PLUS","state":"PREPARE_FOR_SUBMISSION"},\#
    "relationships":{"primaryCategory":{"data":{"type":"appCategories","id":"LIFESTYLE"}},\#
    "secondaryCategory":{"data":null},"primarySubcategoryOne":{"data":null}}}
    """#)

    static let app = single(#"""
    {"type":"apps","id":"6450000001","attributes":{"contentRightsDeclaration":"DOES_NOT_USE_THIRD_PARTY_CONTENT",\#
    "accessibilityUrl":"https://lumen.example/accessibility"}}
    """#)

    static let ageRating = single(#"""
    {"type":"ageRatingDeclarations","id":"age-1","attributes":{"violenceCartoonOrFantasy":"NONE","healthOrWellnessTopics":true,\#
    "socialMedia":false,"messagingAndChat":null,"ageRatingOverrideV2":"NONE"}}
    """#)

    static let reviewDetail = single(#"""
    {"type":"appStoreReviewDetails","id":"review-1","attributes":{"contactFirstName":"Ana","contactLastName":"Ribeiro",\#
    "contactPhone":"+39 011 555 0142","contactEmail":"review@northpier.dev","demoAccountRequired":false,"notes":"No sign-in."}}
    """#)

    static let build = single(#"{"type":"builds","id":"b42","attributes":{"version":"42","usesNonExemptEncryption":false}}"#)

    static let encryptionDeclarations = page([
        #"""
        {"type":"appEncryptionDeclarations","id":"e1","attributes":{"usesEncryption":true,"exempt":true,\#
        "containsProprietaryCryptography":false,"containsThirdPartyCryptography":false,"availableOnFrenchStore":true,\#
        "createdDate":"2026-09-01T10:00:00Z"}}
        """#,
    ])

    /// Apple's own rating: 9+, but Brazil's 10 and France's 13+.
    static let territoryAgeRatings = page([("USA", "NINE_PLUS"), ("DEU", "NINE_PLUS"), ("BRA", "TEN_PLUS"), ("FRA", "THIRTEEN_PLUS")].map { country, rating in
        #"""
        {"type":"territoryAgeRatings","id":"\#(country)-1","attributes":{"appStoreAgeRating":"\#(rating)"},\#
        "relationships":{"territory":{"data":{"type":"territories","id":"\#(country)"}}}}
        """#
    })

    /// Every read of `content(for:versionID:)`, in order.
    static let content: [CannedHTTPResponse] = [
        versions, appInfos, appInfoDetail, app, ageRating, reviewDetail, build, encryptionDeclarations, territoryAgeRatings,
    ]

    /// Where the app is sold: Brazil waits for a tax form.
    static let availability: [CannedHTTPResponse] = [
        single(#"{"type":"appAvailabilities","id":"availability","attributes":{"availableInNewTerritories":true}}"#),
        page([("USA", "AVAILABLE"), ("BRA", "BRAZIL_REQUIRED_TAX_ID")].map { country, status in
            #"""
            {"type":"territoryAvailabilities","id":"t-\#(country)","attributes":{"available":true,"contentStatuses":["\#(status)"]},\#
            "relationships":{"territory":{"data":{"type":"territories","id":"\#(country)"}}}}
            """#
        }),
    ]

    static func declaration(_ id: String, family: String, state: String, supports: [String]) -> String {
        let flags = AccessibilityFeature.allCases.map { #""\#($0.apiKey)":\#(supports.contains($0.apiKey))"# }.joined(separator: ",")
        return #"{"type":"accessibilityDeclarations","id":"\#(id)","attributes":{"deviceFamily":"\#(family)","state":"\#(state)",\#(flags)}}"#
    }

    /// Every read of `accessibility(for:)`, in order.
    static let accessibility: [CannedHTTPResponse] = [
        page([
            declaration("d1", family: "IPHONE", state: "PUBLISHED", supports: ["supportsVoiceover", "supportsLargerText"]),
            declaration("d0", family: "IPHONE", state: "REPLACED", supports: ["supportsVoiceover"]),
            declaration("d2", family: "IPAD", state: "DRAFT", supports: ["supportsVoiceover"]),
            declaration("d3", family: "APPLE_WATCH", state: "DRAFT", supports: []),
        ]),
        versionsWithVision,
        app,
    ]

    /// The app infos, then their localizations' privacy URLs: English with
    /// both, French with the policy only, German with neither.
    static let privacyURLs: [CannedHTTPResponse] = [
        appInfos,
        page([
            #"""
            {"type":"appInfoLocalizations","id":"loc-en","attributes":{"locale":"en-US",\#
            "privacyPolicyUrl":"https://lumen.example/privacy","privacyChoicesUrl":"https://lumen.example/privacy/choices"}}
            """#,
            #"""
            {"type":"appInfoLocalizations","id":"loc-fr","attributes":{"locale":"fr-FR",\#
            "privacyPolicyUrl":"https://lumen.example/fr/confidentialite","privacyChoicesUrl":null}}
            """#,
            #"{"type":"appInfoLocalizations","id":"loc-de","attributes":{"locale":"de-DE"}}"#,
        ]),
        page([]),
    ]

    /// The same app with a tvOS version, and English's text for Apple TV.
    static let privacyURLsWithTVOS: [CannedHTTPResponse] = [
        appInfos,
        page([
            #"""
            {"type":"appInfoLocalizations","id":"loc-en","attributes":{"locale":"en-US",\#
            "privacyPolicyUrl":"https://lumen.example/privacy","privacyPolicyText":"Lumen keeps your journal on your device."}}
            """#,
            #"{"type":"appInfoLocalizations","id":"loc-de","attributes":{"locale":"de-DE"}}"#,
        ]),
        page([version("tv13", "1.3", state: "READY_FOR_DISTRIBUTION", platform: "TV_OS")]),
    ]
}
