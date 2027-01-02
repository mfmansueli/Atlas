//
//  ReleaseViewModel+Blockers.swift
//  Atlas
//

import Foundation

// What stops the version, worked out once (`SubmissionFacts`) for the
// version card and the Submit sheet: the sheet's choices, the version's
// store page and App Information as the window keeps it.
extension ReleaseViewModel {
    /// The version's facts with the sheet's choices: the build picked and
    /// the encryption answer given.
    var submissionFacts: SubmissionFacts? {
        guard let status else { return nil }
        _ = appInformationReads
        let information = appInformationModel()
        return SubmissionFacts(
            build: selectedBuild,
            hasReadyBuild: status.builds.contains(where: \.isSelectable),
            whatsNew: whatsNewRows,
            encryption: options.encryption,
            isReviewInformationComplete: status.isReviewInformationComplete,
            compliance: information?.complianceReport.map(SubmissionFacts.ComplianceCounts.init),
            unansweredAgeRating: information?.unansweredAgeRatingQuestions,
            screenshots: screenshotsModel().flatMap { Self.screenshotFacts($0, versionID: status.version.id) }
        )
    }

    /// The primary language's screenshots, from Screenshots' model when it
    /// has read this version.
    static func screenshotFacts(_ model: ScreenshotsViewModel, versionID: String) -> SubmissionFacts.Screenshots? {
        let context = model.context
        // A read that failed or hasn't finished knows nothing of the sets.
        guard model.isLoaded, !model.isLoading, model.errorMessage == nil, context.version.id == versionID else { return nil }
        let primary = context.primaryLocale
        let display = context.family.mainDisplay
        return SubmissionFacts.Screenshots(
            primary: primary,
            displayType: display,
            // An app on one device needs that one's; another platform's
            // version may have brought sets of its own.
            hasAny: context.family.hasIPhoneAndIPad
                ? model.live.hasOwnSet(locale: primary.code)
                : model.live.set(locale: primary.code, displayType: display) != nil
        )
    }

    /// What stops the version, in the sheet's order.
    var submissionBlockers: [SubmissionBlocker] {
        submissionFacts?.blockers ?? []
    }

    /// Reads App Information and Screenshots from the models the window
    /// keeps for the app (`models`), making App Information's when no
    /// section has read it yet.
    func readSections(
        from models: @escaping @MainActor () -> AppSectionModels, refreshCount: @escaping @MainActor () -> Int, summaries: AppSummaryStore?
    ) {
        appInformationModel = { models().appInformation.flatMap { $0.isLoaded ? $0 : nil } }
        screenshotsModel = { models().screenshots?.screenshots }
        readAppInformation = { [app, services, queue, versions, suggestions, push] in
            let kept = models()
            await kept.finishWarming(.appInformation)
            if kept.appInformation?.isLoaded == true { return }
            // Kept as a read ahead: the Overview, the Submit sheet and the
            // section itself wait for one read.
            await kept.warm(.appInformation) {
                let information = kept.appInformation ?? AppInformationViewModel(
                    app: app, services: services.appInformation, queue: queue, versions: versions, suggestions: suggestions, summaries: summaries, push: push
                )
                kept.appInformation = information
                await AppInformationSectionView.read(information, into: kept, refreshCount: refreshCount())
            }
        }
    }

    /// App Information's model, read when nothing has read it yet: App
    /// Compliance and the age rating can stop the submission too.
    func readAppInformationIfNeeded() async {
        guard appInformationModel() == nil, let readAppInformation else { return }
        await readAppInformation()
        appInformationReads += 1
    }
}
