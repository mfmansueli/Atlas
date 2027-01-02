//
//  PageTestModel+Cards.swift
//  Atlas
//

import Foundation

extension PageTestModel {
    /// The page now, then each version of the draft or of the test at
    /// Apple.
    var cards: [PageTestCard] {
        switch stage {
        case .preparing: draftCards
        case let .waiting(test), let .running(test), let .used(test, _): cards(of: test)
        }
    }

    private var pageShots: [PageTestShot] { (snapshot?.pageShots ?? []).map(PageTestShot.live) }

    private func pageCard(share: PageTestShare) -> PageTestCard {
        PageTestCard(
            id: "page", title: String(localized: "Your page now", comment: "kind:title · page test, the card of the page without the test"), share: share.page,
            caption: String(localized: "People who aren’t in the test see it too.", comment: "kind:caption · page test, under Your page now"),
            shots: pageShots, isPageNow: true
        )
    }

    private var draftCards: [PageTestCard] {
        let share = PageTestShare(traffic: draft.trafficProportion, versions: draft.versions.count)
        return [pageCard(share: share)] + draft.versions.map { version in
            PageTestCard(
                id: version.id.uuidString, title: draft.title(of: version), share: share.version,
                caption: version.news.caption ?? String(localized: "Nothing new yet", comment: "kind:caption · page test, a version without changes"),
                icon: icon(of: version), shots: shots(of: version), problem: problem(of: version)?.cardText
            )
        }
    }

    private func cards(of test: PageTestAtApple) -> [PageTestCard] {
        let share = test.share
        return [pageCard(share: share)] + test.versions.map { version in
            PageTestCard(
                id: version.id, title: test.title(of: version), share: share.version,
                caption: version.news.caption
                    ?? String(localized: "Same as your page", comment: "kind:caption · page test, a version without changes at Apple"),
                icon: version.treatment.iconName.map { .named($0, template: version.treatment.iconURLTemplate) } ?? .app,
                shots: version.shots.isEmpty ? pageShots : version.shots.map(PageTestShot.live)
            )
        }
    }

    /// The icon of the build by that name, else the image chosen for it.
    func icon(of version: PageTestVersionDraft) -> PageTestCard.Icon {
        guard let icon = version.icon else { return .app }
        if let built = snapshot?.icons.first(where: { $0.name == icon.name }) { return .named(built.name, template: built.urlTemplate) }
        return icon.filePath.map { .file(URL(fileURLWithPath: $0)) } ?? .named(icon.name, template: nil)
    }

    /// What people see first: iPhone's screenshots in the app's first
    /// language, else iPad's; the page's own when the version has none.
    private func shots(of version: PageTestVersionDraft) -> [PageTestShot] {
        let locale = snapshot?.primaryLocale ?? ""
        let files = PageTestDevices.all.lazy.map { version.files(.screenshots, on: $0, in: locale) }.first { !$0.isEmpty }
            ?? version.sets.first { $0.media == .screenshots }?.files ?? []
        return files.isEmpty ? pageShots : files.map { .file(URL(fileURLWithPath: $0.path)) }
    }
}
