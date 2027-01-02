//
//  AppWorkspaceView+Title.swift
//  Atlas
//

import SwiftUI

extension AppWorkspaceView {
    /// “32 suggestions in 6 languages · 3 not pushed” under the section's
    /// title; on Overview, the app.
    var sectionStatus: WorkspaceSectionStatus {
        let section = navigator.section
        var notPushed = changes.count(for: app.id, section: section)
        if section == .screenshots {
            notPushed += push.screenshots.plans(for: [app.id]).reduce(0) { $0 + $1.countedItems.count }
            notPushed += push.screenshots.extras.plans(for: [app.id]).reduce(0) { $0 + $1.items.count }
        }
        let lead = section == .overview ? overviewLead : nil
        let rule = autoReply.rule(for: app.id)
        let note = section == .reviews && rule.isOn && !pro.isFree
            ? (rule.isPaused ? String(localized: "auto-reply paused") : String(localized: "auto-reply on")) : nil
        let waiting = section == .analytics ? analytics?.findingsBadgeCount(for: app.id) ?? 0 : counts.count(for: section)
        return WorkspaceSectionStatus(
            section: section, waiting: waiting, notPushed: notPushed, lead: lead, note: note, facts: sectionFacts(for: section),
            wait: statusWait(isPageLoading: isPageLoading)
        )
    }

    /// “Alba”, or “Reading Alba from Apple…” before its version is read:
    /// the version itself is in the page's card and in the sidebar.
    private var overviewLead: String {
        if isSampleApp { return SampleText.overviewSubtitle }
        guard sectionModels?.keptModels(for: app.id)?.release?.isReadingFirst == true else { return app.name }
        return LoadingCopy.reading(appName: app.name)
    }

    /// The status line's part about Refresh. The Overview says in its own
    /// banner that Apple didn't answer, so its line doesn't say it again.
    var titleRefresh: RefreshState {
        let isInBanner = navigator.section == .overview && sectionModels?.keptModels(for: app.id)?.release?.loadError != nil
        return isInBanner ? .idle : navigator.refreshState
    }

    /// What the section's line says besides its count, from what the
    /// section (or its read ahead) already read.
    private func sectionFacts(for section: AppWorkspaceSection) -> WorkspaceSectionStatus.Facts {
        var facts = WorkspaceSectionStatus.Facts(oldPricesMissing: counts.oldPricesMissing)
        let kept = sectionModels?.keptModels(for: app.id)
        let context = kept?.storePage?.context ?? versions?.context(for: app.id)
        if section == .storePage || section == .screenshots, let context, context.stage.isWithApple { facts.sentWith = context.nextNumber }
        switch section {
        case .storePage:
            facts.languages = Set(suggestions.toReview(for: app.id, area: .storePage).compactMap { suggestion -> String? in
                guard case let .storePage(code) = suggestion.target.scope else { return nil }
                return code
            }).count
            if kept?.storePage?.isCheckingSuggestions == true { facts.reading = LoadingCopy.reading(appName: app.name) }
        case .screenshots:
            facts.captures = kept?.screenshots?.screenshots?.capturesStatus
            facts.pageTest = kept?.screenshots?.screenshots?.pageTestStatus
        case .productPages:
            if let model = kept?.productPages, model.state.value != nil { facts.pages = model.pages.count }
        case .inAppEvents:
            if let model = kept?.events, model.state.value != nil {
                facts.events = model.events.count
                facts.eventsNeedingArtwork = model.events.count { WorkspaceSectionStatus.Facts.waitsForArtwork($0) && !model.missingArt(of: $0).isEmpty }
            } else if let read = eventsStore?.lastRead(for: app.id) {
                facts.events = read.count
                facts.eventsNeedingArtwork = WorkspaceSectionStatus.Facts.eventsNeedingArtwork(read)
            }
        case .reviews:
            facts.rating = ratingAverage
            if let archive = reviewsStore?.archive(for: app.id), archive.fetchedAt != nil { facts.withoutReply = archive.needsReplyCount }
        case .analytics:
            facts.days = kept?.analytics?.days
            facts.analyticsStatus = if let model = kept?.analytics {
                model.availability.toolbarText
            } else {
                analytics?.availability(for: app.id).toolbarText
            }
        default:
            break
        }
        return facts
    }
}
