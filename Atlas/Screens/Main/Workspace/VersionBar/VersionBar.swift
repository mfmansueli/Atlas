//
//  VersionBar.swift
//  Atlas
//

import SwiftUI

/// The bar over a page that goes with the app's version (README-DS §20):
/// one sentence that says what the person is looking at, and the buttons
/// for it. `leading` is the Store Page's language picker; it keeps its
/// place whatever the sentence says. At most one filled button. On a narrow
/// page the text wraps and the buttons take a second line: nothing is cut.
/// `error` is why the last button didn't work, and `footer` a line that
/// belongs to the buttons.
struct VersionBar<Leading: View, Buttons: View, Footer: View>: View {
    let tone: VersionBarTone
    let title: String
    let text: String
    var error: String?
    var identifier = "versionBar"
    var textIdentifier = "versionBar.text"
    var errorIdentifier = "versionBar.error"
    @ViewBuilder var leading: () -> Leading
    @ViewBuilder var buttons: () -> Buttons
    @ViewBuilder var footer: () -> Footer

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            WrappingRow(pinsFirst: hasLeading) {
                leading()
                words
                    .growsInRow(minWidth: Metrics.versionBarTextMinWidth)
                buttons()
            }
            if let error {
                InlineMessage.error(error)
                    .padding(.leading, Spacing.xxSmall)
                    .accessibilityIdentifier(errorIdentifier)
            }
            footer()
        }
        .padding(.vertical, Spacing.xSmall)
        .padding(.leading, hasLeading ? Spacing.xSmall : Spacing.medium)
        .padding(.trailing, Metrics.versionBarTrailing)
        .frame(maxWidth: .infinity, minHeight: Metrics.versionBarMinHeight)
        // As tall as its lines: squeezed by a tall page, a frame with only a
        // minimum height would let them spill over its edges.
        .fixedSize(horizontal: false, vertical: true)
        .background {
            shape.fill(tone.background).depth(tone.depth)
        }
        .overlay {
            shape.strokeBorder(edge, lineWidth: contrast == .increased ? Metrics.versionEdgeContrast : Metrics.versionEdge)
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(identifier)
        // Another tab or language, or Apple's answer: VoiceOver says what
        // the page is now. A count that changes stays quiet.
        .onChange(of: title) {
            AccessibilityNotification.Announcement("\(title). \(text)").post()
        }
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: Metrics.versionBarTextSpacing) {
            Text(title)
                .atlasTextStyle(.headline)
                .foregroundStyle(Palette.label)
            if !text.isEmpty {
                Text(text)
                    .atlasTextStyle(.callout)
                    .foregroundStyle(Palette.label2)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.leading, hasLeading ? Spacing.xxSmall : 0)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(textIdentifier)
    }

    private var hasLeading: Bool { Leading.self != EmptyView.self }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.popover, style: .continuous)
    }

    /// The tint is enough of an edge, except with Increase Contrast.
    private var edge: Color {
        if contrast == .increased { return Palette.separator2 }
        return tone == .read ? Palette.separator : .clear
    }
}

extension VersionBar where Footer == EmptyView {
    init(
        tone: VersionBarTone, title: String, text: String, error: String? = nil,
        @ViewBuilder leading: @escaping () -> Leading, @ViewBuilder buttons: @escaping () -> Buttons
    ) {
        self.init(tone: tone, title: title, text: text, error: error, leading: leading, buttons: buttons, footer: { EmptyView() })
    }
}

extension VersionBar where Leading == EmptyView, Footer == EmptyView {
    init(tone: VersionBarTone, title: String, text: String, error: String? = nil, @ViewBuilder buttons: @escaping () -> Buttons) {
        self.init(tone: tone, title: title, text: text, error: error, leading: { EmptyView() }, buttons: buttons, footer: { EmptyView() })
    }
}

#Preview {
    VStack(spacing: Spacing.medium) {
        VersionBar(tone: .read, title: "This is what people see now", text: "You can only change Promotional Text here. Everything else goes in 1.4.") {
            Button {} label: { Text(verbatim: "Edit for 1.4") }.primaryButton()
        }
        VersionBar(tone: .write, title: "Apple approved 1.4", text: "It isn’t out yet. These texts go out when you release it.") {
            Button {} label: { Text(verbatim: "Release 1.4 Now") }.primaryButton()
        }
        VersionBar(tone: .withApple, title: "Apple is reviewing 1.4", text: "To change one, cancel the submission first.", error: "Apple didn’t answer.") {
            Button("Cancel Submission…") {}.secondaryButton()
        }
    }
    .padding()
    .frame(width: 760)
}
