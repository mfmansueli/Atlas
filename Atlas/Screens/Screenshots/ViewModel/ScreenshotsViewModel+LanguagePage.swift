//
//  ScreenshotsViewModel+LanguagePage.swift
//  Atlas
//

import CoreGraphics
import Foundation

// The Screenshots language page: one language's screenshots large, with the
// captions an assistant suggested drawn on them, the language bar over it,
// Accept and Dismiss per caption, Accept All Languages, and All Languages
// at a glance. Accepting writes the caption as "Proposed by Claude Code";
// the changed renders then wait in Review & Push like any others.
extension ScreenshotsViewModel {
    // MARK: - Languages

    /// The languages with their own screenshots, primary first.
    /// The languages on the store page, those Atlas makes screenshots for
    /// first (primary first), then the ones on the version that are
    /// restored or use the primary language's: any of them can get
    /// screenshots by hand.
    var pageLocales: [StoreLocale] {
        var codes = matrix.localizedLocales.isEmpty ? [context.primaryLocale.code] : matrix.localizedLocales
        let onVersion = Set(context.localizations.keys.map(\.code))
        let handLocales = Set((document?.handSets ?? []).map(\.locale))
        for code in matrix.restoredLocales + matrix.fallbackLocales + handLocales.sorted() where !codes.contains(code) {
            guard onVersion.contains(code) || handLocales.contains(code) || live.hasOwnSet(locale: code) else { continue }
            codes.append(code)
        }
        return codes.compactMap { code in locales.first { $0.code == code } ?? StoreLocaleCatalog.locale(code: code) }
    }

    /// The language in view: the one picked, else the primary one.
    var currentPageLocale: StoreLocale {
        if let pageLocale, pageLocales.contains(pageLocale) { return pageLocale }
        return pageLocales.first ?? context.primaryLocale
    }

    /// Captions waiting to be accepted or dismissed, in every language.
    /// None while Apple has the version: they wait with it
    /// (`waitingSuggestionCount`) and come back after. None either in an app
    /// whose devices have no captions (Apple Watch).
    var proposedCaptions: [ProposedCaption] {
        canEditCaptions && hasCaptionedDevice ? document?.openProposedCaptions ?? [] : []
    }

    /// What a screenshot (or a language) that's as App Store Connect has it
    /// is: "On the App Store", "In 1.4" or "Sent".
    var unchangedTitle: String { shotsPlace.title }

    /// A cell's state in words, with where the version is for one that has
    /// nothing left to push.
    func stateTitle(of cell: ScreenshotCell) -> String {
        cell.state == .live ? unchangedTitle : cell.state.title
    }

    func proposedCaptions(in locale: StoreLocale) -> [ProposedCaption] {
        proposedCaptions.filter { $0.locale == locale.code }
    }

    func proposedCaption(locale: String, slot: Int) -> ProposedCaption? {
        proposedCaptions.first { $0.locale == locale && $0.slot == slot }
    }

    /// The language bar: each language with its suggested captions; the
    /// ones without screenshots of their own on the device in view are
    /// listed last, under "Uses English (U.S.) screenshots".
    func languageBarModel(acceptsRightAway: Bool) -> LanguageBarModel {
        let counts = Dictionary(grouping: proposedCaptions, by: \.locale).mapValues(\.count)
        let primary = context.primaryLocale.code
        return LanguageBarModel(
            entries: pageLocales.map { locale in
                LanguageBarEntry(
                    locale: locale,
                    count: counts[locale.code] ?? 0,
                    usesPrimary: locale.code != primary && ownCount(locale: locale.code, displayType: displayType) == 0
                )
            },
            current: currentPageLocale,
            acceptsRightAway: acceptsRightAway,
            reuseGroupTitle: String(localized: "Uses \(primaryLocaleName) screenshots", comment: "kind:section-title")
        )
    }

    /// iPhone, iPad, Mac and the devices with screens of their own, as the
    /// set has them. Mac shows as soon as the app has a macOS version, so
    /// its first screenshots can be added by hand before any capture or
    /// set (README-Manual). Without any, the app's own device.
    var pageDisplays: [ScreenshotDisplayType] {
        let rendered = matrix.displays.filter { matrix.slotCount(on: $0) > 0 }
        let displays = ScreenshotDisplayType.studio.filter { display in
            rendered.contains(display) || matrix.handDisplays.contains(display) || (display == .mac && runsOnMac)
        }
        return displays.isEmpty ? [context.family.mainDisplay] : displays
    }

    /// "Template: Caption above device (v4). Autopilot makes a new look."
    var templateLine: String? {
        guard let template = document?.template else { return nil }
        let version = document?.history?.currentNumber ?? 0
        let name = version > 0 ? "\(template.name) (v\(version))" : template.name
        return String(localized: "Template: \(name). Autopilot makes a new look.")
    }

    /// "Caption suggested", "Not pushed", "On the App Store" or "Sent"
    /// under a screenshot.
    func pageStatus(of cell: ScreenshotCell) -> (title: String, isSuggested: Bool) {
        if cell.state == .willBeDeleted { return (cell.state.title, false) }
        if cell.image.renderJob != nil, cell.hand?.isChanged != true, proposedCaption(for: cell) != nil {
            return (String(localized: "Caption suggested"), true)
        }
        if cell.state.isPending { return (cell.state.title, false) }
        if cell.state.isFailed { return (cell.state.title, false) }
        return (unchangedTitle, false)
    }

    /// "3 captions suggested", or the language's state, for All Languages.
    func pageStatus(of locale: StoreLocale) -> String {
        let count = proposedCaptions(in: locale).count
        if count == 1 { return String(localized: "1 caption suggested") }
        if count > 1 { return String(localized: "\(count) captions suggested") }
        let items = handPageItems(locale: locale.code, displayType: displayType)
        let pending = items.count { $0.cell.state.isPending }
        if pending > 0, !showsSentShots { return String(localized: "\(pending) not pushed") }
        if showsSentShots ? !hasSentShots(items) : items.isEmpty, locale.code != context.primaryLocale.code {
            return String(localized: "Uses \(context.primaryLocale.name)")
        }
        return unchangedTitle
    }

    /// All Languages' strip under a language: its own screenshots on the
    /// device in view, in order, without the ones a push deletes. Empty
    /// when it uses the primary language's.
    func allLanguagesThumbnails(of locale: StoreLocale) -> [ScreenshotHandPageItem] {
        handPageItems(locale: locale.code, displayType: displayType).filter { !$0.isDeleted }
    }

    /// VoiceOver's row in All Languages: "German, 3 captions suggested, 6
    /// screenshots".
    func allLanguagesAccessibilityLabel(of locale: StoreLocale) -> String {
        let count = allLanguagesThumbnails(of: locale).count
        var parts = [locale.name, pageStatus(of: locale)]
        if count == 1 { parts.append(String(localized: "1 screenshot", comment: "kind:label")) }
        if count > 1 { parts.append(String(localized: "\(count) screenshots", comment: "kind:label")) }
        return parts.joined(separator: ", ")
    }

    // MARK: - Previews

    /// The slot drawn with the suggested caption, from the template; or,
    /// when `suggested` is false, with the caption it has now.
    func proposedPreview(for caption: ProposedCaption, suggested: Bool = true, on display: ScreenshotDisplayType) -> SlotPreview? {
        guard let document else { return nil }
        let previews = ProposedCaptionPreview(document: document, primaryLocale: context.primaryLocale, engine: layoutEngine, ratings: ratings)
        return previews.preview(for: caption, suggested: suggested, on: display)
    }

    /// The device the Accept All sheet draws captions on: the one in view
    /// when the template lays it out, else iPhone, or the app's own device.
    var acceptAllDisplay: ScreenshotDisplayType {
        renderedDisplays.contains(displayType) && matrix.slotCount(on: displayType) > 0 ? displayType : context.family.mainDisplay
    }

    /// The capture image a suggested caption's preview draws, at the
    /// language page's size; asked for when missing.
    func captureImage(for preview: SlotPreview) -> CGImage? {
        let width = Int(preview.job.layout.canvas.display.thumbnailWidth(phone: 500, tablet: 940))
        guard let capture = preview.job.capture else { return nil }
        if let image = captureImages.image(for: capture, width: width) { return image }
        captureImages.request([capture], width: width)
        return nil
    }

    /// What the caption reads now, "" without one.
    func currentHeadline(locale: String, slot: Int) -> String {
        document?.captions.caption(locale: locale, slot: slot)?.headline ?? ""
    }

    // MARK: - Accept All

    func acceptAllCaptionsSelection() -> AcceptAllSelection {
        let display = acceptAllDisplay
        let groups = pageLocales.compactMap { locale -> AcceptAllGroup? in
            let items = proposedCaptions(in: locale).map { caption in
                AcceptAllItem(
                    id: caption.id,
                    title: caption.title,
                    source: caption.source,
                    current: currentHeadline(locale: caption.locale, slot: caption.slot),
                    suggested: caption.item.headline,
                    reason: caption.reason,
                    screenshot: AcceptAllScreenshot.make(
                        now: proposedPreview(for: caption, suggested: false, on: display),
                        suggested: proposedPreview(for: caption, on: display)
                    )
                )
                .reading(caption.layers, lines: TranslationLines.lines(locale: caption.locale, kind: .text))
            }
            guard !items.isEmpty else { return nil }
            return AcceptAllGroup(id: locale.code, title: locale.name, regionCode: locale.regionCode, isRightToLeft: locale.isRTL, items: items)
        }
        return AcceptAllSelection(kind: .screenshots, groups: groups, focus: currentPageLocale.code)
    }

    /// The language bar's Accept All Languages: right away when the person
    /// said not to ask, otherwise the sheet.
    func acceptAllCaptions(withoutAsking: Bool) async {
        guard withoutAsking else {
            isAcceptAllCaptionsPresented = true
            return
        }
        // What sounds off to a native speaker waits for the person (board 77).
        let all = proposedCaptions
        let captions = all.filter { caption in
            !(TranslationLines.lines(locale: caption.locale, kind: .text).showsSounds && caption.layers?.soundsOff == true)
        }
        var text = AcceptAllKind.screenshots.acceptedText(captions.count, groups: Set(captions.map(\.locale)).count, withoutAsking: true)
        if captions.count < all.count { text += " " + AcceptAllKind.screenshots.soundsOffLeftText(all.count - captions.count) }
        await decide(Set(captions.map(\.id)), accept: true, toast: text)
    }

    /// The sheet's Accept: what was left ticked.
    func acceptCaptions(ids: Set<String>, turnedOffAsking: Bool) async {
        isAcceptAllCaptionsPresented = false
        let captions = proposedCaptions.filter { ids.contains($0.id) }
        await decide(Set(captions.map(\.id)), accept: true, toast: AcceptAllKind.screenshots.acceptedText(
            captions.count, groups: Set(captions.map(\.locale)).count, turnedOffAsking: turnedOffAsking
        ))
    }

    /// "Accept 3 in German".
    func acceptCaptionsHere() async {
        let locale = currentPageLocale
        let captions = proposedCaptions(in: locale)
        let text = captions.count == 1
            ? String(localized: "Accepted 1 caption in \(locale.name). In Review & Push.")
            : String(localized: "Accepted \(captions.count) captions in \(locale.name). In Review & Push.")
        await decide(Set(captions.map(\.id)), accept: true, toast: text)
    }

    func acceptCaption(_ caption: ProposedCaption) async {
        await decide(
            [caption.id], accept: true,
            toast: String(localized: "Accepted 1 caption. Nothing is sent yet.", comment: "kind:toast · Screenshots, one suggested caption")
        )
    }

    func dismissCaption(_ caption: ProposedCaption) async {
        await decide([caption.id], accept: false, toast: String(localized: "Screenshot \(caption.slot + 1) caption dismissed."), offersReview: false)
    }

    /// Use and Edit: accepts the caption and opens it in Captions, to edit
    /// there.
    func useAndEditCaption(_ caption: ProposedCaption) async {
        await decide([caption.id], accept: true, toast: nil)
        tab = .captions
        captions.select(caption.key)
    }

    func undoCaptionToast() async {
        let undo = captionUndo
        captionUndo = nil
        captionToast = nil
        await undo?()
    }

    private func decide(_ ids: Set<String>, accept: Bool, toast text: String?, offersReview: Bool = true) async {
        guard var document, !ids.isEmpty else { return }
        let before = document
        guard document.decideCaptions(ids, accept: accept, date: .now) > 0 else { return }
        let started = await commit(document)
        captionUndo = { [weak self] in await self?.undo(to: before, started: started) }
        if let text {
            captionToast = ToastMessage(text: text, canUndo: true, actionTitle: accept && offersReview ? String(localized: "Review & Push") : nil)
        }
    }
}
