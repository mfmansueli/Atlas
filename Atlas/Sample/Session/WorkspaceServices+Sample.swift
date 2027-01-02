//
//  WorkspaceServices+Sample.swift
//  Atlas
//

import Foundation

extension WorkspaceServices {
    /// Lumen Journal's made-up data for every section of the Sample App,
    /// with what `ledger` says was pushed laid over it and 1.4 where
    /// `state` has it. Pricing reads Analytics' sales through `sales`. None
    /// of them can ask App Store Connect anything.
    static func sample(ledger: SampleLedger, state: SampleReleaseState, folder: SampleFolder, sales: LivePricingSales) -> WorkspaceServices {
        var storePage = SampleStorePageServices(releaseState: state)
        storePage.whatsNew = SampleReleaseData.whatsNew
        storePage.ledger = ledger
        let documents: any ScreenshotsDocumentStore = folder.url("Screenshots").map { FileScreenshotsDocumentStore(root: $0) }
            ?? InMemoryScreenshotsDocumentStore()
        let screenshots = SampleScreenshotsServices(documentCenter: ScreenshotsDocumentCenter(diskStore: documents), store: documents)
        screenshots.initialTab = .preview
        screenshots.opensLanguagePage = true
        screenshots.drawsPushedLiveSets = true
        storePage.screenshots = SamplePushingScreenshotsServices(
            base: screenshots,
            push: SampleScreenshotPushServices(folder: folder) { [storePage] app in
                try await ScreenshotsContext(content: storePage.content(for: app, versionID: nil))
            },
            pageTests: SamplePageTestServices(folder: folder) { [storePage] app in try await storePage.content(for: app, versionID: nil).versions }
        )
        var pricing = SamplePricingServices()
        pricing.ledger = ledger
        pricing.liveSales = sales
        return WorkspaceServices(
            appList: SampleAppListServices(apps: [SampleApps.lumen]),
            pricing: pricing,
            storePage: storePage,
            appInformation: sampleAppInformation(state: state, ledger: ledger),
            retention: SampleRetentionServices(ledger: ledger),
            appPriceAvailability: SampleAppPriceAvailabilityServices(ledger: ledger),
            // No fixed context: Analytics reads the languages, prices and
            // retention messages the other sections show.
            analytics: SampleAnalyticsServices(fixedContext: nil),
            reviews: SampleReviewsServices(),
            release: SampleReleaseServices(state: state),
            inAppEvents: SampleInAppEventsServices(review: state, ledger: ledger),
            productPages: SampleProductPagesServices(review: state, ledger: ledger),
            nominations: SampleNominationsServices(ledger: ledger),
            promotedPurchases: SamplePromotedPurchasesServices(ledger: ledger),
            push: SampleGuardTransport()
        )
    }

    /// Every question Apple asks before a review is answered, so the
    /// reviewer reaches Submit with one text to accept.
    private static func sampleAppInformation(state: SampleReleaseState, ledger: SampleLedger) -> SampleAppInformationServices {
        var information = SampleAppInformationServices()
        information.releaseState = state
        information.ledger = ledger
        var content = SampleAppInformationContent.lumen(versionID: nil)
        for question in AgeRatingQuestion.allCases {
            content.ageRating.apiValues[question.apiKey] = question.defaultAnswer.apiValue
        }
        content.ageRating.answers = AgeRatingAnswers(attributes: content.ageRating.apiValues)
        information.lumenContent = content
        information.lumenCompliance = SampleAppInformationContent.settledCompliance
        var notes = information.notes.notes(for: SampleApps.AppID.lumen)
        notes.exportAnswers = EncryptionAnswer.exempt.answers
        notes.compliance.regulatedMedicalDevice = false
        notes.compliance.declared = [.medicalDevice, .securityAssessment, .aiGeneratedContent]
        information.notes.setNotes(notes, for: SampleApps.AppID.lumen)
        return information
    }
}
