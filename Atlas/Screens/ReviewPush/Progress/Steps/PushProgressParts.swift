//
//  PushProgressParts.swift
//  Atlas
//

import SwiftUI

/// The countries or languages of one step: the refused ones first with
/// Apple's reason, once per reason, then the others in columns by name,
/// each with its state.
struct PushProgressParts: View {
    let parts: PushStepParts

    private struct Named: Identifiable {
        var id: String
        var name: String
        var state: PushProgressState
    }

    var body: some View {
        let named = parts.parts.map { Named(id: $0.id, name: parts.name(of: $0.id), state: $0.state) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        VStack(alignment: .leading, spacing: Spacing.xSmall) {
            ForEach(refusals(among: named), id: \.reason) { refusal in
                PushProgressRefusal(names: refusal.names, reason: refusal.reason)
            }
            AdaptiveGridLayout(minimumWidth: Metrics.pushPartMinWidth, spacing: Spacing.xxSmall) {
                ForEach(named.filter { $0.state.failureReason == nil }) { part in
                    HStack(spacing: Spacing.xxSmall) {
                        PushStatusIcon(state: part.state, isStill: true)
                        Text(part.name)
                            .lineLimit(1)
                            .truncationMode(.tail)
                            .foregroundStyle(part.state == .done ? Palette.label : Palette.label2)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .help(part.name)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text([part.name, part.state.title].joined(separator: ", ")))
                    .accessibilityIdentifier("push.part.\(part.id)")
                }
            }
        }
        .font(.subheadline)
    }

    /// Each reason once, in the order of the first country refused for it.
    private func refusals(among named: [Named]) -> [(reason: String, names: [String])] {
        named.reduce(into: []) { groups, part in
            guard let reason = part.state.failureReason else { return }
            if let index = groups.firstIndex(where: { $0.reason == reason }) {
                groups[index].names.append(part.name)
            } else {
                groups.append((reason, [part.name]))
            }
        }
    }
}
