//
//  ReviewSuggestionBox.swift
//  Atlas
//

import SwiftUI

/// A suggested reply under a review: in the reviewer's language, with what
/// it means, who suggested it, and Dismiss, Edit… and Send Reply. It says
/// the reply is public before it's sent. Written by Reply Automatically
/// (board 58), it says when it goes out by itself, with Send Now and
/// Don't Send, or why it waits for the person. Landing while the person
/// looks it arrives (effect 2); Send Reply settles it (effect 5): the tint
/// goes and a check draws while it sends, and the card closes as the reply
/// takes its place. A send that fails gives the tint back. Suggested for
/// a review that already has a reply (`replacing`), it's labelled as a
/// replacement, shows the reply Now and the New one, and Replace Reply
/// sends it in place of Apple's response.
struct ReviewSuggestionBox: View {
    let review: AppReview
    let suggestion: ReviewReplySuggestion
    let isSending: Bool
    /// Reply Automatically's record of it, if it wrote it.
    var autoReply: AutoReplyDraft?
    /// The published reply it replaces, for a replacement.
    var replacing: ReviewReply?
    let onDismiss: () -> Void
    let onEdit: () -> Void
    let onSend: () -> Void
    /// Don't Send on a reply that goes out by itself.
    var onDontSend: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isSettling = false
    @State private var shown = Version.new

    /// Now | New on a replacement.
    private enum Version: Hashable {
        case now
        case new
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            HStack(spacing: Spacing.small) {
                Text(label)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Palette.ai)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let confidence = suggestion.layers?.confidence { HowSureMeter(confidence: confidence) }
                SuggestionSourceTag(source: .assistant(client: suggestion.source))
            }
            if let replacing {
                FittingSegmentedPicker(
                    label: String(localized: "Reply shown", comment: "kind:segment"),
                    options: [
                        (Version.now, String(localized: "Now", comment: "kind:segment")),
                        (Version.new, String(localized: "New", comment: "kind:segment")),
                    ],
                    selection: $shown
                )
                .accessibilityIdentifier("reviews.replacement.version.\(review.id)")
                if let why = suggestion.why {
                    Text(why)
                        .font(.subheadline)
                        .foregroundStyle(Palette.label2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier("reviews.replacement.why.\(review.id)")
                }
                if shown == .now {
                    Text(replacing.text)
                        .font(.callout)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .environment(\.layoutDirection, ReviewLanguage.isRightToLeft(review.languageCode) ? .rightToLeft : .leftToRight)
                        .accessibilityIdentifier("reviews.replacement.now.\(review.id)")
                }
            }
            if replacing == nil || shown == .new {
                newText
            }
            if !suggestion.meaning.isEmpty, replacing == nil || shown == .new {
                Text("In \(ReviewLanguage.appLanguageName): \(suggestion.meaning)")
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if autoReply != nil {
                // The countdown keeps its word minute by minute.
                TimelineView(.periodic(from: .now, by: 30)) { context in
                    if let line = autoLine(now: context.date) {
                        Label(line.text, systemImage: line.icon)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(line.isWarning ? Palette.warnMark : Palette.label2)
                            .accessibilityIdentifier("reviews.suggestion.auto.\(review.id)")
                    }
                }
            }
            HStack(spacing: Spacing.small) {
                Text(footnote)
                    .font(.subheadline)
                    .foregroundStyle(Palette.label2)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if isScheduled {
                    Button("Don’t Send", action: onDontSend)
                        .accessibilityIdentifier("reviews.suggestion.dontSend.\(review.id)")
                } else {
                    Button("Dismiss") { AIDecided.dismiss(reduceMotion: reduceMotion, commit: onDismiss) }
                        .accessibilityIdentifier("reviews.suggestion.dismiss.\(review.id)")
                }
                Button("Edit…", action: onEdit)
                    .accessibilityIdentifier("reviews.suggestion.edit.\(review.id)")
                // Repeated on every review card: a tinted row action.
                Button(sendTitle, action: send)
                    .buttonStyle(.bordered)
                    .tint(.accentColor)
                    .disabled(isSending)
                    .accessibilityIdentifier("reviews.suggestion.send.\(review.id)")
            }
            .controlSize(.regular)
            .buttonBorderShape(.capsule)
        }
        .padding(.horizontal, Spacing.medium)
        .padding(.vertical, 10)
        .background(isSettling ? Palette.raised : Palette.aiSurface, in: shape)
        .overlay(shape.strokeBorder(isSettling ? Palette.separator : Palette.aiMark.opacity(0.35), lineWidth: isSettling ? 0.5 : 1))
        .aiArrived(key: arrivalKey, arrivedAt: suggestion.date)
        .aiDecided(isSettling: isSettling)
        .onChange(of: isSending) { _, sending in
            // Still here once it stopped sending: it didn't go.
            if !sending, isSettling {
                withAnimation(MotionTiming.base.animation) { isSettling = false }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("reviews.suggestion.\(review.id)")
    }

    private var newText: some View {
        SuggestedText(suggestion.text, arrivalKey: arrivalKey, arrivedAt: suggestion.date)
            .font(.callout)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.layoutDirection, ReviewLanguage.isRightToLeft(review.languageCode) ? .rightToLeft : .leftToRight)
            .accessibilityIdentifier("reviews.suggestion.text.\(review.id)")
    }

    private var footnote: String {
        if SampleStage.isOpen { return SampleText.replyNote }
        return replacing == nil
            ? String(localized: "Public on the App Store. You can edit or delete it later.")
            : String(localized: "Replaces your reply on the App Store. You can edit or delete it later.", comment: "kind:label")
    }

    private var sendTitle: String {
        if replacing != nil { return String(localized: "Replace Reply", comment: "kind:button") }
        return isScheduled ? String(localized: "Send Now") : String(localized: "Send Reply")
    }

    /// The suggestion it shows: a new draft in its place arrives again.
    private var arrivalKey: String { "\(review.id)|\(suggestion.date.timeIntervalSinceReferenceDate)" }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.banner, style: .continuous)
    }

    /// Send Reply: it settles at once and closes when the reply is sent
    /// (`ReviewCard` animates that); the send doesn't wait for the check.
    private func send() {
        if !reduceMotion {
            withAnimation(MotionTiming.base.animation) { isSettling = true }
        }
        onSend()
    }

    private var isScheduled: Bool { autoReply?.state.isScheduled == true }

    /// "Sends by itself in 42 min", "Waits for you: it mentions a crash".
    private func autoLine(now: Date) -> (text: String, icon: String, isWarning: Bool)? {
        guard let autoReply else { return nil }
        switch autoReply.state {
        case let .scheduled(sendAt):
            return (Self.sendsText(sendAt, now: now), "clock", false)
        case let .needsYou(reason):
            return (String(localized: "Waits for you: \(reason)"), "hand.raised", true)
        case .drafted:
            return (String(localized: "Drafted automatically. Nothing goes out until you send it."), "envelope", false)
        case .held:
            return (String(localized: "Won’t go out by itself. Send it when you like."), "pause.circle", false)
        case .sent:
            return nil
        }
    }

    /// "Sends by itself in 42 min", or "Sends by itself at the next tick"
    /// once it's due.
    static func sendsText(_ sendAt: Date, now: Date) -> String {
        let minutes = Int((sendAt.timeIntervalSince(now) / 60).rounded(.up))
        guard minutes > 0 else { return String(localized: "Sends by itself in a moment") }
        if minutes < 60 { return String(localized: "Sends by itself in \(minutes) min") }
        return String(localized: "Sends by itself at \(sendAt.formatted(date: .omitted, time: .shortened))")
    }

    /// "Suggested reply, in German", or "A reply is optional" for 5 stars.
    private var label: String {
        if replacing != nil {
            let language = review.languageCode.isEmpty ? ReviewLanguage.appLanguageName : ReviewLanguage.name(of: review.languageCode)
            return String(localized: "New reply suggested, in \(language). It replaces yours.", comment: "kind:label")
        }
        if autoReply != nil {
            return AppleModelSource.isSource(suggestion.source)
                ? String(localized: "Reply drafted by Apple’s model", comment: "kind:label")
                : String(localized: "Reply drafted by Claude")
        }
        if review.replyIsOptional { return String(localized: "A reply is optional") }
        let language = review.languageCode.isEmpty ? ReviewLanguage.appLanguageName : ReviewLanguage.name(of: review.languageCode)
        return String(localized: "Suggested reply, in \(language)")
    }
}
