//
//  SubmitBuildPage.swift
//  Atlas
//

import SwiftUI

/// "Build for 1.4": the newest one Apple processed comes chosen; the ones
/// that can't go say why.
struct SubmitBuildPage: View {
    @Bindable var model: SubmitSheetModel

    var body: some View {
        SubmitPage(
            title: String(localized: "Build for \(model.release.versionString)", comment: "kind:sheet-title · Submit sheet, choosing the version’s build"),
            sentence: String(localized: "The one Apple reviews, and people get.", comment: "kind:description · Submit sheet, choosing the version’s build"),
            footer: model.release.isRefreshingBuilds ? LoadingCopy.builds.line ?? LoadingCopy.builds.spoken : ""
        ) {
            VStack(spacing: 0) {
                ForEach(builds) { build in
                    if build.id != builds.first?.id { Divider() }
                    SubmitChoiceRow(
                        title: build.title(version: model.release.versionString), detail: Self.detail(build, now: model.release.now()),
                        isSelected: model.buildID == build.id, isEnabled: build.isSelectable, identifier: "submit.build.\(build.number)"
                    ) { model.buildID = build.id }
                }
            }
        } buttons: {
            SubmitChoiceButtons(
                model: model, title: String(localized: "Use This Build", comment: "kind:button · Submit sheet, choosing the version’s build"),
                isEnabled: builds.contains { $0.id == model.buildID && $0.isSelectable }
            ) { model.useBuild() }
        }
    }

    /// The ones that can go first, the newest on top.
    private var builds: [ReleaseBuild] {
        let builds = model.release.status?.builds ?? []
        return builds.filter(\.isSelectable) + builds.filter { !$0.isSelectable }
    }

    /// "Uploaded 12 minutes ago · Apple is still processing it".
    static func detail(_ build: ReleaseBuild, now: Date) -> String {
        guard !build.isSelectable, let uploaded = build.uploaded else { return build.detail }
        let relative = RelativeDateTimeFormatter()
        relative.unitsStyle = .full
        let ago = relative.localizedString(for: uploaded, relativeTo: now)
        let when = now.timeIntervalSince(uploaded) < 86400
            ? String(localized: "Uploaded \(ago)", comment: "kind:description · a build, 12 minutes ago")
            : String(localized: "Uploaded \(uploaded.formatted(.dateTime.month(.abbreviated).day()))")
        return "\(when) · \(build.detail)"
    }
}
