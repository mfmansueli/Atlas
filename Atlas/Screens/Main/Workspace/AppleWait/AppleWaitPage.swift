//
//  AppleWaitPage.swift
//  Atlas
//

import SwiftUI

/// A section's page, and above it why its answers take longer while Apple
/// asks for fewer requests (README-DS §35). Every section is shown through
/// it, so none has a copy: the sentence over the grey rows, "Paused until
/// 15:10" over content, or the small empty state of a section that was
/// never read. The page stays underneath and goes on reading; the rest of
/// it works as always.
struct AppleWaitPage<Content: View>: View {
    /// Nil while nothing waits, or not for long enough to say so.
    let text: AppleWaitText?
    /// Grey rows stand for the whole page (`PageSkeletonKey`).
    @Binding var isPageLoading: Bool
    @ViewBuilder let content: Content

    /// The wait the sheet explains: it stays open when the wait ends.
    @State private var explained: AppleWait?
    /// What VoiceOver heard about, so it hears of each wait once.
    @State private var announced: Date?

    var body: some View {
        VStack(spacing: 0) {
            if let text, let notice {
                Group {
                    switch notice {
                    case .line: AppleWaitLine(text: text.sentence)
                    case .note: AppleLongWaitNote(text: text) { explained = text.wait }
                    case .empty: AppleWaitEmptyCard(text: text) { explained = text.wait }
                    }
                }
                .padding(.horizontal, Spacing.xLarge)
                .padding(.top, Spacing.large)
            }
            content
                .environment(\.appleWaitSentence, notice == .line ? text?.sentence : nil)
                .onPreferenceChange(PageSkeletonKey.self) { isPageLoading = $0 }
                // Under a notice the page takes the height that's left: its
                // own least height would push the notice off the window.
                .frame(minHeight: notice == nil ? nil : 0, maxHeight: notice == nil ? nil : .infinity, alignment: .top)
                .opacity(notice == .empty ? 0 : 1)
                .allowsHitTesting(notice != .empty)
                .accessibilityHidden(notice == .empty)
        }
        .sheet(item: $explained) { wait in
            AppleWaitWhySheet(text: AppleWaitText(wait: wait, section: text?.section ?? .overview))
                .pageControlSize()
        }
        .onChange(of: text?.wait, initial: true) { announce() }
        #if DEBUG
        .task {
            guard AppleWaitDebugLaunch.explains else { return }
            AppleWaitDebugLaunch.explains = false
            explained = text?.wait
        }
        #endif
    }

    private enum Notice {
        case line, note, empty
    }

    /// A short wait with content is only in the status line: the page
    /// doesn't move.
    private var notice: Notice? {
        guard let text else { return nil }
        if text.wait.isLong { return isPageLoading ? .empty : .note }
        return isPageLoading ? .line : nil
    }

    /// Said once, politely (low priority), as Refresh says its end.
    private func announce() {
        guard let text, announced != text.wait.startedAt else { return }
        announced = text.wait.startedAt
        // The grey rows have said what loads.
        let loading = isPageLoading ? AppleWaitSectionText(section: text.section).loading : nil
        var announcement = AttributedString(text.spoken(loading: loading))
        announcement.accessibilitySpeechAnnouncementPriority = .low
        AccessibilityNotification.Announcement(announcement).post()
    }
}
