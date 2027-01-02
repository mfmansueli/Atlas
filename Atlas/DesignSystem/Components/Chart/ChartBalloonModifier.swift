//
//  ChartBalloonModifier.swift
//  Atlas
//

import Charts
import SwiftUI

/// A chart that says what its marks are, one at a time (README-DS §37): the
/// pointer over a mark's column shows its tooltip beside it, inside the
/// plot. The keyboard reaches the same facts: Tab enters the chart, ← and →
/// move from mark to mark, Esc leaves. VoiceOver reads the chart as one
/// element, adjustable mark by mark, with the tooltip's text as its value.
/// The chart dims its other marks while `shown` has one.
struct ChartBalloonModifier<Mark: Identifiable>: ViewModifier {
    let identifier: String
    /// The chart in a sentence, for VoiceOver.
    let label: String
    let marks: ChartBalloonMarks<Mark>
    @Binding var shown: Mark.ID?
    let column: (Mark, ChartProxy) -> ClosedRange<CGFloat>?
    let text: (Mark) -> ChartBalloonText

    @AccessibilityFocusState private var isFocused: Bool
    @FocusState private var hasKeyboard: Bool

    func body(content: Content) -> some View {
        content
            .chartOverlay { proxy in
                GeometryReader { geometry in
                    if let plot = proxy.plotFrame.map({ geometry[$0] }) { pointerLayer(proxy, plot: plot) }
                }
            }
            .contentShape(.focusEffect, RoundedRectangle(cornerRadius: Radius.field, style: .continuous))
            .focusable(!marks.marks.isEmpty)
            .focused($hasKeyboard)
            .onKeyPress(keys: [.leftArrow, .rightArrow], phases: [.down, .repeat]) { press in
                shown = marks.mark(from: shown, step: press.key == .leftArrow ? -1 : 1)?.id
                return .handled
            }
            .onKeyPress(.escape) {
                shown = nil
                hasKeyboard = false
                return .handled
            }
            .onChange(of: hasKeyboard) {
                // A click keeps the mark under the pointer.
                shown = hasKeyboard ? marks.mark(shown)?.id ?? marks.start?.id : nil
            }
            .accessibilityElement(children: .ignore)
            // Without a role macOS keeps the value out of `AXValue`.
            .accessibilityAddTraits(.isImage)
            .accessibilityLabel(Text(label))
            .accessibilityValue(Text(marks.mark(shown).map { text($0).spoken } ?? ""))
            .accessibilityAdjustableAction { direction in
                shown = marks.mark(from: shown, step: direction == .decrement ? -1 : 1)?.id
            }
            .accessibilityFocused($isFocused)
            .onChange(of: isFocused) { if !isFocused { shown = nil } }
            .accessibilityIdentifier(identifier)
            // A balloon taller than a small chart goes over the line under it.
            .zIndex(shown == nil ? 0 : 1)
            #if DEBUG
            .modifier(ChartBalloonDebugOpener(chart: identifier, count: marks.marks.count) { shown = marks.marks.dropLast($0).last?.id })
            #endif
    }

    /// Follows the pointer over the plot, the whole height of a mark's
    /// column, and draws the balloon beside that column.
    private func pointerLayer(_ proxy: ChartProxy, plot: CGRect) -> some View {
        ZStack(alignment: .topLeading) {
            Color.clear
                .contentShape(.rect)
                .onContinuousHover { phase in
                    let pointed: Mark.ID? = switch phase {
                    case let .active(location): marks.mark(at: location.x - plot.minX) { column($0, proxy) }?.id
                    case .ended: nil
                    }
                    if pointed != shown { shown = pointed }
                }
            if let mark = marks.mark(shown), let bar = column(mark, proxy) {
                let place = ChartBalloonPlacement(bar: bar, plotWidth: plot.width)
                ChartBalloon(text: text(mark))
                    .frame(width: place.width, alignment: place.side == .trailing ? .leading : .trailing)
                    .offset(x: plot.minX + place.x, y: plot.minY)
            }
        }
    }
}

extension View {
    /// A balloon for each of this chart's `marks` (`ChartBalloonModifier`):
    /// `column` is the part of the plot a mark answers for.
    func chartBalloon<Mark: Identifiable>(
        _ identifier: String,
        label: String,
        marks: ChartBalloonMarks<Mark>,
        shown: Binding<Mark.ID?>,
        column: @escaping (Mark, ChartProxy) -> ClosedRange<CGFloat>?,
        text: @escaping (Mark) -> ChartBalloonText
    ) -> some View {
        modifier(ChartBalloonModifier(identifier: identifier, label: label, marks: marks, shown: shown, column: column, text: text))
    }
}
