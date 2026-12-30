//
//  ReviewChangeRow.swift
//  Atlas
//

import SwiftUI

/// One pending change: checkbox, flag and title, old → new with the price
/// change, who made it and a discard button. Conflicts and blocks show
/// underneath; blocked changes can't be checked. A change with an option
/// (e.g. "Publish to the App Store") shows its switch underneath, and its
/// old and new values on two lines. An assistant's change shows how sure
/// it is beside its tag, and its gloss and details underneath.
struct ReviewChangeRow: View {
    let change: PendingChange
    let isSelected: Bool
    let onToggle: () -> Void
    let onDiscard: () -> Void
    let onKeepMine: () -> Void
    let onUseRemote: () -> Void
    let onPickAlternative: (_ keepAlternative: Bool) -> Void
    var onSetOption: @MainActor (Bool) -> Void = { _ in }
    var onAccept: @MainActor () -> Void = {}
    /// Opens an event image or video large; nil leaves it a picture.
    var onOpenArtwork: (@MainActor () -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.small) {
            HStack(spacing: Spacing.small) {
                Toggle(isOn: Binding(get: { isSelected && !change.isBlocked }, set: { _ in onToggle() })) {
                    EmptyView()
                }
                .toggleStyle(.checkbox)
                .labelsHidden()
                .disabled(change.isBlocked)
                .accessibilityLabel(Text("Select \(change.title)"))
                if let region = change.flagRegion {
                    FlagTile(regionCode: region)
                }
                // A tag's title is the whole sentence: never cut to the column.
                Text(change.title)
                    .lineLimit(change.appTag == nil ? 1 : 2)
                    .frame(width: change.appTag == nil ? 170 : nil, alignment: .leading)
                values
                Spacer(minLength: Spacing.small)
                if let waiting = change.waitingText() {
                    Text(waiting)
                        .atlasTextStyle(.footnote)
                        .foregroundStyle(Palette.label2)
                        .lineLimit(1)
                        .fixedSize()
                        .accessibilityIdentifier("review.waiting.\(change.id)")
                }
                if let confidence = change.layers?.confidence { HowSureMeter(confidence: confidence) }
                SourceTag(source: change.source)
                Button(action: onDiscard) {
                    Image(systemName: "xmark")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.borderless)
                .help("Discard this change")
                .accessibilityLabel(Text("Discard \(change.title)"))
                .accessibilityIdentifier("review.discard.\(change.id)")
            }
            if let conflict = change.remoteConflict {
                RemoteConflictView(mine: change.newValue, conflict: conflict, onKeepMine: onKeepMine, onUseRemote: onUseRemote)
            } else if let alternative = change.alternative {
                AlternativeConflictView(yours: change.newValue, alternative: alternative, onPick: onPickAlternative)
            } else if let reason = change.blockedReason {
                Label(reason, systemImage: "exclamationmark.circle.fill")
                    .font(.subheadline)
                    .foregroundStyle(Palette.err)
                    .padding(.leading, 26)
            } else if let note = change.awaitingAcceptance {
                HStack(spacing: Spacing.small) {
                    Label(note, systemImage: "hand.raised")
                        .font(.subheadline)
                        .foregroundStyle(Palette.label2)
                    Button("Accept", action: onAccept)
                        .controlSize(.regular)
                        .rowActionButton()
                        .accessibilityLabel(Text("Accept \(change.title)"))
                        .accessibilityIdentifier("review.accept.\(change.id)")
                }
                .padding(.leading, 26)
            }
            if let layers = change.layers ?? change.alternative?.layers {
                ReviewChangeLayers(layers: layers)
            }
            let issues = change.guidelineIssues
            if !issues.isEmpty {
                // A warning, not a block: the person may know better.
                Label(issues.map(\.message).joined(separator: "\n"), systemImage: "exclamationmark.triangle.fill")
                    .font(.subheadline)
                    .foregroundStyle(Palette.warn)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 26)
                    .accessibilityIdentifier("review.guideline.\(change.id)")
            }
            if let artwork = change.requests.lazy.compactMap(InAppEventArtworkPush.init).first {
                artworkThumbnail(artwork)
                    .padding(.leading, 26)
            }
            // A product's App Review screenshot: the image the push uploads
            // (README — Pricing: review screenshots, Review & Push).
            if let screenshot = PurchaseReviewScreenshotChangeBuilder.screenshot(in: change) {
                ReviewShotThumbnail(
                    url: URL(filePath: screenshot.path), width: 36,
                    label: String(localized: "Review screenshot for \(change.title)", comment: "kind:accessibility-label")
                )
                .padding(.leading, 26)
                .accessibilityIdentifier("review.reviewScreenshot.\(change.id)")
            }
            if let option = change.option {
                ReviewChangeOptionView(changeID: change.id, option: option, onSet: onSetOption)
                    .padding(.leading, 26)
            }
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, Spacing.small)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("review.row.\(change.id)")
    }

    @ViewBuilder
    private func artworkThumbnail(_ artwork: InAppEventArtworkPush) -> some View {
        let thumbnail = InAppEventArtworkThumbnail(path: artwork.path, isVideo: artwork.isVideo)
        if let onOpenArtwork {
            Button(action: onOpenArtwork) { thumbnail }
                .buttonStyle(.plain)
                .contentShape(Rectangle())
                .pointerStyle(.zoomIn)
                .help(artwork.isVideo ? Text("Play the video large") : Text("See the image large"))
                .accessibilityLabel(artwork.isVideo ? Text("Play the video large") : Text("See the image large"))
                .accessibilityIdentifier("review.artwork.\(change.id)")
        } else {
            thumbnail
        }
    }

    @ViewBuilder
    private var values: some View {
        if let words = change.wordsText {
            // The two whole lists would look the same cut to a line.
            Text(words)
                .font(.callout)
                .fontWeight(.semibold)
                .lineLimit(2)
                .help(change.newValue)
                .accessibilityIdentifier("review.words.\(change.id)")
        } else if change.option != nil {
            stackedValues
        } else {
            inlineValues
        }
    }

    /// Old over "→ new", for values too long to share a line.
    private var stackedValues: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(change.oldValue.isEmpty ? String(localized: "Empty") : change.oldValue)
                .foregroundStyle(Palette.label2)
            Text("\(Image(systemName: "arrow.right")) \(change.newValue.isEmpty ? String(localized: "Empty") : change.newValue)")
        }
        .lineLimit(1)
        .font(.callout)
    }

    private var inlineValues: some View {
        HStack(spacing: Spacing.xSmall) {
            Text(change.oldValue.isEmpty ? String(localized: "Empty") : change.oldValue)
                .foregroundStyle(Palette.label2)
                .lineLimit(1)
                .layoutPriority(-1)
            Image(systemName: "arrow.right")
                .font(.footnote)
                .foregroundStyle(Palette.label3)
                .accessibilityLabel(Text("to"))
            Text(change.newValue.isEmpty ? String(localized: "Empty") : change.newValue)
                .fontWeight(.semibold)
                .lineLimit(1)
            if let delta = change.deltaPercent {
                DeltaPill(percent: delta)
            }
        }
        .monospacedDigit()
    }
}

#Preview {
    ReviewChangeRow(
        change: PendingChange(
            id: "price.annual.BRA",
            appID: "1",
            section: .subscriptionPricing,
            group: "Subscription Pricing · Lumen Plus Annual",
            title: "Brazil",
            flagRegion: "BR",
            oldValue: "R$ 219,90",
            newValue: "R$ 109,90",
            deltaPercent: -50,
            source: .suggestion,
            requests: []
        ),
        isSelected: false,
        onToggle: {},
        onDiscard: {},
        onKeepMine: {},
        onUseRemote: {},
        onPickAlternative: { _ in }
    )
    .frame(width: 760)
}
