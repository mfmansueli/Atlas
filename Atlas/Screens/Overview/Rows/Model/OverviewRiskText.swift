//
//  OverviewRiskText.swift
//  Atlas
//

import Foundation

/// What App Review may stop on, as an Overview row: what's wrong in plain
/// words, why it matters, and the fix that's done right here when Atlas
/// can do it.
struct OverviewRiskText {
    /// The version being prepared.
    var version: String
    var checkedAt: Date?
    var primaryLocale: String?
    /// The primary language's What’s New already names this version.
    var primaryNamesVersion = false
    /// So "Alba 1.2.1: …" reads as a version too.
    var appName = ""

    static let supportMissingID = "\(ReviewRiskCheckID.links.rawValue):supportURL.missing"

    /// Whether it's between the version and Apple. A link missing only in
    /// other languages isn't, and neither is what's only worth a look:
    /// those wait under "When you have time".
    static func isInTheWay(_ risk: ReviewRisk, primary: String?) -> Bool {
        risk.level != .check && !isSupportToCopy(risk, primary: primary)
    }

    /// The Support URL is there in the primary language, and can be copied.
    static func isSupportToCopy(_ risk: ReviewRisk, primary: String?) -> Bool {
        guard risk.id == supportMissingID, let primary else { return false }
        let missing = locales(of: risk)
        return !missing.isEmpty && !missing.contains(primary)
    }

    static func locales(of risk: ReviewRisk) -> [String] {
        ReviewRiskNextUpSource.locales(of: risk)
    }

    // MARK: - The row

    func row(_ risk: ReviewRisk, canPutOff: Bool = false) -> OverviewRowContent {
        if let old = otherVersion(risk) { return whatsNewRow(risk, names: old, canPutOff: canPutOff) }
        if let link = OverviewLinkFix(risk) { return linkRow(risk, link: link, canPutOff: canPutOff) }
        if Self.isSupportToCopy(risk, primary: primaryLocale) { return supportRow(risk, canPutOff: canPutOff) }
        let destination = ReviewRiskDestination.intent(for: risk.check)
        let codes = Self.locales(of: risk)
        return OverviewRowContent(
            id: "risk.\(risk.id)", tone: .neutral, lead: .symbol(risk.check == .links ? "link" : "exclamationmark.triangle"), title: risk.title,
            line: Self.whereText(risk),
            detail: OverviewRowContent.Detail(
                why: risk.why, next: risk.fix.advice, more: codes.count > 1 ? Self.names(codes) : nil, source: Self.source(risk),
                actionTitle: String(localized: "Show", comment: "kind:button · an open Overview row, opens where it’s fixed"),
                action: .effect(.open(risk.check.section, destination ?? Self.languageIntent(risk))), canPutOff: true
            )
        )
    }

    /// "Description · German", or how many places there are.
    private static func whereText(_ risk: ReviewRisk) -> String {
        guard let first = risk.evidence.first else { return risk.check.name }
        let codes = locales(of: risk)
        return codes.count > 1
            ? String(localized: "\(risk.check.name) · \(codes.count) languages", comment: "kind:description · an Overview row, where a risk is")
            : first.place
    }

    private static func languageIntent(_ risk: ReviewRisk) -> WorkspaceIntent? {
        guard risk.check.section == .storePage else { return nil }
        return locales(of: risk).first.map { .showLanguage($0) }
    }

    static func source(_ risk: ReviewRisk) -> OverviewRowSource {
        OverviewRowSource(assistant: risk.foundBy, howSure: risk.howSure)
    }

    /// Every language, for a decision taken once for all of them.
    static func names(_ codes: [String]) -> String {
        codes.map { StoreLocaleCatalog.locale(code: $0)?.name ?? $0 }.formatted(.list(type: .and))
    }

    // MARK: - What’s New names another version

    /// The version What’s New names instead of this one: "1.2.1".
    func otherVersion(_ risk: ReviewRisk) -> String? {
        guard risk.check == .whatsNew, risk.id.hasSuffix("otherVersion") else { return nil }
        return risk.evidence.lazy.compactMap { WhatsNewVersionMention.otherVersion(in: $0.excerpt, preparing: version, appName: appName) }.first
    }

    private func whatsNewRow(_ risk: ReviewRisk, names old: String, canPutOff: Bool) -> OverviewRowContent {
        let codes = Self.locales(of: risk)
        let count = codes.count
        let only = codes.first.map { StoreLocaleCatalog.locale(code: $0)?.name ?? $0 } ?? ""
        return OverviewRowContent(
            id: "risk.\(risk.id)", tone: .neutral, lead: .symbol("doc.text"),
            title: String(localized: "What’s New has the wrong version", comment: "kind:title · an Overview row"),
            line: count == 1
                ? String(localized: "\(only) still says \(old)", comment: "kind:description · an Overview row, What’s New names another version")
                : String(localized: "\(count) languages still say \(old)", comment: "kind:description · an Overview row, What’s New names another version"),
            detail: OverviewRowContent.Detail(
                why: whatsNewWhy(count: count, only: only, old: old),
                next: String(
                    localized: "Atlas changes only the version number. You check it before it’s sent.", comment: "kind:description · an open Overview row"
                ),
                more: count > 1 ? Self.names(codes) : nil,
                source: Self.source(risk),
                actionTitle: count == 1
                    ? String(localized: "Fix It", comment: "kind:button · an open Overview row, What’s New in one language")
                    : String(localized: "Fix All \(count)", comment: "kind:button · an open Overview row, What’s New in many languages"),
                action: .effect(.fixWhatsNewVersion(old: old, new: version, locales: codes, riskID: risk.id)), canPutOff: canPutOff
            )
        )
    }

    private func whatsNewWhy(count: Int, only: String, old: String) -> String {
        if primaryNamesVersion, let primaryLocale, let primary = StoreLocaleCatalog.locale(code: primaryLocale)?.name {
            return count == 1
                ? String(
                    localized: "\(primary) says \(version), but \(only) still says \(old).",
                    comment: "kind:why · an open Overview row, What’s New names another version"
                )
                : String(
                    localized: "\(primary) says \(version), but \(count) other languages still say \(old).",
                    comment: "kind:why · an open Overview row, What’s New names another version"
                )
        }
        return String(
            localized: "This update is \(version). Apple reads What’s New as what changed in it.",
            comment: "kind:why · an open Overview row, What’s New names another version"
        )
    }

    /// The row right after Fix All.
    static func whatsNewFixed(riskID: String, version: String, count: Int) -> OverviewRowContent {
        .done(
            id: "risk.\(riskID)",
            title: String(localized: "What’s New says \(version) in every language", comment: "kind:title · an Overview row, done"),
            line: count == 1
                ? String(localized: "Fixed in 1 language", comment: "kind:done-state · an Overview row")
                : String(localized: "Fixed in \(count) languages", comment: "kind:done-state · an Overview row")
        )
    }

    // MARK: - Links

    private func linkRow(_ risk: ReviewRisk, link: OverviewLinkFix, canPutOff: Bool) -> OverviewRowContent {
        OverviewRowContent(
            id: "risk.\(risk.id)", tone: .neutral, lead: .symbol("link"), title: link.brokenTitle,
            line: String(localized: "Apple opens it during review", comment: "kind:description · an Overview row, a link that doesn’t open"),
            detail: OverviewRowContent.Detail(
                why: linkWhy(risk),
                next: String(
                    localized: "Put in a link that works, or fix the page on your site.", comment: "kind:description · an open Overview row, a broken link"
                ),
                source: Self.source(risk),
                actionTitle: String(localized: "Edit Link…", comment: "kind:button · an open Overview row, a broken link"),
                action: .editLink(link), canPutOff: canPutOff
            )
        )
    }

    /// "On Nov 27 the link showed “page not found”."
    private func linkWhy(_ risk: ReviewRisk) -> String {
        guard let checkedAt else { return risk.why }
        let day = checkedAt.formatted(.dateTime.month(.abbreviated).day())
        return risk.howSure == .sure
            ? String(localized: "On \(day) the link showed “page not found”.", comment: "kind:why · an open Overview row, a broken link")
            : String(localized: "On \(day) the page didn’t answer.", comment: "kind:why · an open Overview row, a broken link")
    }

    private func supportRow(_ risk: ReviewRisk, canPutOff: Bool) -> OverviewRowContent {
        let codes = Self.locales(of: risk)
        let count = codes.count
        let primary = primaryLocale.map { StoreLocaleCatalog.locale(code: $0)?.name ?? $0 } ?? ""
        return OverviewRowContent(
            id: "risk.\(risk.id)", tone: .neutral, lead: .symbol("globe"),
            title: count == 1
                ? String(localized: "Add the support link in 1 language", comment: "kind:title · an Overview row")
                : String(localized: "Add the support link in \(count) languages", comment: "kind:title · an Overview row"),
            line: String(localized: "\(primary) already has it", comment: "kind:description · an Overview row, a link the primary language has"),
            detail: OverviewRowContent.Detail(
                why: String(localized: "Apple hides App Support where the link is missing.", comment: "kind:why · an open Overview row, the support link"),
                next: count == 1
                    ? String(
                        localized: "Atlas copies the \(primary) link to it. You check it before it’s sent.",
                        comment: "kind:description · an open Overview row, the support link"
                    )
                    : String(
                        localized: "Atlas copies the \(primary) link to the other \(count) languages. You check it before it’s sent.",
                        comment: "kind:description · an open Overview row, the support link"
                    ),
                more: count > 1 ? Self.names(codes) : nil,
                source: Self.source(risk),
                actionTitle: count == 1
                    ? String(localized: "Copy It", comment: "kind:button · an open Overview row, the support link")
                    : String(localized: "Copy to All \(count)", comment: "kind:button · an open Overview row, the support link"),
                action: .effect(.copyPrimaryField(.supportURL, locales: codes)), canPutOff: canPutOff
            )
        )
    }
}
