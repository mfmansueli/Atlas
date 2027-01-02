//
//  SampleAppInformationContent.swift
//  Atlas
//

import Foundation

/// Lumen Journal's App Information as the design draws it: Lifestyle and
/// Health & Fitness, no third-party content, version 1.4 being prepared
/// (1.3 is live), an age rating questionnaire whose 2025 questions aren't
/// answered yet, Ana Ribeiro as App Review's contact, and build 212 using
/// exempt encryption only. Accessibility comes in the design's states
/// (`AccessibilitySample`). Other sample apps get their released version.
enum SampleAppInformationContent {
    static let liveVersionID = SampleStorePageContent.liveVersionID
    static let ageRatingDeclarationID = "lumen-age"
    static let reviewDetailID = "lumen-review-14"
    /// The build the release card has on 1.4.
    static let buildID = SampleFacts.buildID(SampleFacts.buildNumber)

    static let versions = SampleReleasePhase.prepare.versions

    static var general: GeneralValues {
        GeneralValues(
            primaryCategory: "LIFESTYLE",
            secondaryCategory: "HEALTH_AND_FITNESS",
            contentRights: .doesNotUseThirdPartyContent,
            copyright: "© \(SampleFacts.year) Northpier Studio",
            release: SampleFacts.release,
            streamlinedPurchasing: true
        )
    }

    static let review = AppReviewValues(
        firstName: "Ana",
        lastName: "Ribeiro",
        phone: "+39 011 555 0142",
        email: "review@northpier.dev",
        notes: """
        Lumen has no account or sign-in. Lumen Plus can be bought with a sandbox account from the paywall in Settings → Lumen Plus. \
        Weekly reflections appear once a week has three or more entries.
        """
    )

    /// The questions App Store Connect has answers for: everything but the
    /// ones Claude Code answers in `info-age`.
    static var ageRating: AgeRatingValues {
        let unanswered: Set<AgeRatingQuestion> = [
            .wellness, .userGeneratedContent, .messaging, .webAccess, .advertising, .parentalControls, .ageAssurance,
        ]
        var values: [String: AppInformationAPIValue] = [AppInformationChangeBuilder.overrideAttribute: .string("NONE")]
        for question in AgeRatingQuestion.allCases where !unanswered.contains(question) {
            values[question.apiKey] = question.defaultAnswer.apiValue
        }
        return AgeRatingValues(
            answers: AgeRatingAnswers(attributes: values), override: nil, currentRating: "4+", territories: territoryRatings, apiValues: values
        )
    }

    /// Apple's own rating in each country, for what's saved now.
    static var territoryRatings: AgeRatingTerritoryValues {
        var values = Dictionary(uniqueKeysWithValues: TerritoryCatalog.standard.territories.map { ($0.id, "FOUR_PLUS") })
        values.merge(["BRA": "L", "KOR": "ALL", "VNM": "ZERO_ZERO"]) { _, new in new }
        return AgeRatingTerritoryValues(values: values)
    }

    /// Lumen where Apple shows other ratings than its answers add up to:
    /// Brazil's own, and France's 18+.
    static var ageRatingOfficial: AppInformationContent {
        var content = lumen(versionID: nil)
        for question in AgeRatingQuestion.allCases { content.ageRating.apiValues[question.apiKey] = question.defaultAnswer.apiValue }
        content.ageRating.answers = AgeRatingAnswers(attributes: content.ageRating.apiValues)
        content.ageRating.territories?.values.merge(["BRA": "TWELVE_PLUS", "FRA": "EIGHTEEN_PLUS"]) { _, new in new }
        return content
    }

    /// Lumen with every question answered but the two Apple wants by
    /// January 12, 2027.
    static var ageRatingDue: AppInformationContent {
        var content = lumen(versionID: nil)
        for question in AgeRatingQuestion.allCases {
            content.ageRating.apiValues[question.apiKey] = AgeRatingDeadline.questions.contains(question) ? nil : question.defaultAnswer.apiValue
        }
        content.ageRating.answers = AgeRatingAnswers(attributes: content.ageRating.apiValues)
        return content
    }

    /// `phase` is where Lumen's versions are: 1.4 being prepared by
    /// default.
    static func lumen(versionID: String?, phase: SampleReleasePhase = .prepare) -> AppInformationContent {
        let version = phase.version(id: versionID)
        let isNext = !version.state.isLive
        return AppInformationContent(
            versions: phase.versions,
            version: version,
            ids: AppInformationResourceIDs(
                appID: SampleApps.AppID.lumen,
                appInfoID: isNext ? SampleStorePageContent.appInfoID : SampleStorePageContent.liveAppInfoID,
                ageRatingDeclarationID: ageRatingDeclarationID,
                versionID: version.id,
                reviewDetailID: isNext ? reviewDetailID : "lumen-review-13"
            ),
            general: general,
            ageRating: ageRating,
            review: review,
            export: ExportComplianceValues(
                buildID: isNext ? buildID : SampleFacts.buildID(SampleFacts.liveBuildNumber),
                buildNumber: isNext ? SampleFacts.buildNumber : SampleFacts.liveBuildNumber,
                usesNonExemptEncryption: false
            ),
            appInfoState: phase.appInfoState(of: version)
        )
    }

    /// Any other sample app: one live version, answered and complete.
    static func released(_ app: StoreApp, versionString: String) -> AppInformationContent {
        let version = StorePageVersion(id: "version-\(versionString)", listingVersion: ListingVersion(versionString, state: .readyForDistribution), platform: "IOS")
        var ageRating = ageRating
        for question in AgeRatingQuestion.allCases {
            ageRating.apiValues[question.apiKey] = question.defaultAnswer.apiValue
        }
        return AppInformationContent(
            versions: [version],
            version: version,
            ids: AppInformationResourceIDs(appID: app.id, appInfoID: "\(app.id)-info", ageRatingDeclarationID: "\(app.id)-age", versionID: version.id),
            general: GeneralValues(
                primaryCategory: "PRODUCTIVITY", contentRights: .doesNotUseThirdPartyContent, copyright: "© \(SampleFacts.year) Northpier Studio",
                streamlinedPurchasing: true
            ),
            ageRating: ageRating,
            review: review,
            export: ExportComplianceValues(buildID: "\(app.id)-build", buildNumber: "12", usesNonExemptEncryption: false),
            appInfoState: .readyForDistribution
        )
    }
}
