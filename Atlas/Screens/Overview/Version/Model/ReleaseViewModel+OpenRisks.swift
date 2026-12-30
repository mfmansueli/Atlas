//
//  ReleaseViewModel+OpenRisks.swift
//  Atlas
//

extension ReleaseViewModel {
    /// How many things the Overview's "Apple may reject 1.4 for this" lists,
    /// for the Submit sheet's line. None unless the version is being
    /// prepared.
    func openRiskCount(
        center: ReviewRiskCenter = .shared, fixed: OverviewFixedStore = .shared, putOffs: OverviewPutOffStore = .shared
    ) -> Int {
        guard phase == .prepare, writtenDraft == nil else { return 0 }
        let report = center.lastReport(for: app.id)
        let hidden = Set(fixed.rows(for: app.id, report: report).map(\.id))
            .union(OverviewVersionFacts.askedAbove(submissionBlockers, compliance: appInformationModel()?.complianceReport))
        let primary = content?.primaryLocale.code ?? app.primaryLocale
        return OverviewVersionFacts.openRisks(in: report, primary: primary, hidden: hidden) { putOffs.isPutOff($0, appID: app.id) }.count
    }
}
