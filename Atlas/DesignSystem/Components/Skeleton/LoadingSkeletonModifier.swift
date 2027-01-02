//
//  LoadingSkeletonModifier.swift
//  Atlas
//

import SwiftUI

/// Makes a skeleton one VoiceOver element that reads "Loading <what>"
/// once, not once per grey block, and lets clicks through: nothing on a
/// skeleton can be pressed. A whole page's also reads why its answer takes
/// longer, when Apple asked for fewer requests (README-DS §35).
struct LoadingSkeletonModifier: ViewModifier {
    let message: LoadingMessage
    let identifier: String

    @Environment(\.appleWaitSentence) private var waitSentence

    func body(content: Content) -> some View {
        content
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(message.spoken(waiting: waitSentence)))
            .accessibilityIdentifier(identifier)
            .preference(key: PageSkeletonKey.self, value: message.isWholePage)
    }
}

extension View {
    /// The skeleton reads `message.spoken` to VoiceOver and is found by
    /// `identifier` in UI tests.
    func loadingSkeleton(_ message: LoadingMessage, identifier: String) -> some View {
        modifier(LoadingSkeletonModifier(message: message, identifier: identifier))
    }
}
