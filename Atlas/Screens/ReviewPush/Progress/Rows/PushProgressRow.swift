//
//  PushProgressRow.swift
//  Atlas
//

import SwiftUI

/// One change in a running push: queued ○, sending (spinner), done ✓, or
/// failed with why underneath, Apple's own words behind Details. A change with an option
/// says its step on the right instead of its value: Queued → Sending… →
/// Publishing… → Published, or Saved as a draft. An event's card or
/// details page shows its image or video, which a click opens large. One
/// that takes several steps, or goes to many countries or languages, opens
/// to show where each of them stands.
struct PushProgressRow: View {
    let item: PushItem
    /// The event art it uploads, if it's one.
    var artwork: InAppEventArtworkPush?
    var thumbnailWidth: CGFloat?
    var onOpen: (() -> Void)?
    /// Some row of the push opens, so every one keeps the chevron's column.
    var hasChevronColumn = false
    /// The push's only change: it starts open.
    var startsOpen = false
    @Binding var disclosures: PushProgressDisclosures

    private var rowID: String { PushProgressEntry.changeID(item.id) }

    var body: some View {
        let canOpen = PushProgressStep.canOpen(item)
        VStack(alignment: .leading, spacing: 0) {
            summary(disclosure: canOpen ? disclosure : nil)
            if canOpen, disclosures.isOpen(rowID, startsOpen: startsOpen) {
                PushProgressSteps(rowID: rowID, steps: PushProgressStep.steps(of: item), disclosures: $disclosures)
                    .padding(.leading, stepsInset)
                    .padding(.trailing, Spacing.xLarge)
                    .padding(.bottom, Spacing.small)
            }
        }
    }

    /// Under the title: past the state and the thumbnail.
    private var stepsInset: CGFloat {
        Spacing.xLarge + Metrics.pushStateWidth + Metrics.pushRowSpacing + (thumbnailWidth.map { $0 + Metrics.pushRowSpacing } ?? 0)
    }

    private var disclosure: PushRowDisclosure {
        PushRowDisclosure(
            isOpen: disclosures.isOpen(rowID, startsOpen: startsOpen), title: item.change.title, identifier: "push.row.\(item.id).toggle",
            toggle: { disclosures.toggle(rowID, startsOpen: startsOpen) }
        )
    }

    @ViewBuilder
    private func summary(disclosure: PushRowDisclosure?) -> some View {
        if let artwork {
            layout(disclosure: disclosure, onOpen: onOpen) {
                PushFileThumbnail(
                    url: URL(fileURLWithPath: artwork.path), isVideo: artwork.isVideo,
                    pixelSize: InAppEventArtworkRules.minimumSize(for: artwork.kind)
                )
            }
        } else {
            layout(disclosure: disclosure, onOpen: nil) { EmptyView() }
        }
    }

    private func layout(
        disclosure: PushRowDisclosure?, onOpen: (() -> Void)?, @ViewBuilder thumbnail: @escaping () -> some View
    ) -> some View {
        PushProgressRowLayout(
            state: PushProgressState(item.status), isConflict: item.status == .conflict,
            title: Text("\(Text(item.change.title)) \(Text("· \(item.change.group)").foregroundStyle(Palette.label2))"),
            detail: detail, trailing: trailingText, thumbnailWidth: thumbnailWidth,
            hasChevronColumn: hasChevronColumn, disclosure: disclosure,
            accessibilityText: String(localized: "\(item.change.title) · \(item.change.group), \(statusText), \(trailingText)")
                + (detail.map { ", \(RefreshProblem.copy(fromText: $0).summary)" } ?? ""),
            identifier: "push.row.\(item.id)", onOpen: onOpen, thumbnail: thumbnail
        )
    }

    /// The new value, or the option's step for a change that has one.
    private var trailingText: String {
        guard let option = item.change.option else { return item.change.newValue }
        switch item.status {
        case .queued: return String(localized: "Queued")
        case .sending: return item.isSendingOption ? option.progressTitle : String(localized: "Sending…")
        case .done: return option.finishedTitle
        case .failed, .conflict, .notSent: return item.change.newValue
        }
    }

    private var detail: String? {
        switch item.status {
        case let .failed(text): text
        case .conflict: String(localized: "Changed in App Store Connect since your last fetch. It's back in review.")
        case let .notSent(reason): reason
        case .sending: item.progressNote
        case .done: item.doneNote
        case .queued: nil
        }
    }

    private var statusText: String {
        switch item.status {
        case .queued: String(localized: "Queued")
        case .sending: String(localized: "Sending")
        case .done: String(localized: "Done")
        case .failed: String(localized: "Failed")
        case .conflict: String(localized: "Conflict")
        case .notSent: String(localized: "Not sent")
        }
    }
}
