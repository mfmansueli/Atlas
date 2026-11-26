//
//  ScreenshotAddSheet.swift
//  Atlas
//

import SwiftUI

/// Add Screenshots: the files dropped or chosen, each checked (wrong sizes
/// and those over 10 are skipped, never scaled), after the last screenshot
/// of this language or of every language with its own.
struct ScreenshotAddSheet: View {
    @Bindable var viewModel: ScreenshotsViewModel
    let locale: StoreLocale

    @State private var files: [ScreenshotHandChosenFile]
    @State private var scope: ScreenshotHandScope = .one
    @State private var isTargeted = false

    init(viewModel: ScreenshotsViewModel, locale: StoreLocale, initialFiles: [ScreenshotHandChosenFile]) {
        self.viewModel = viewModel
        self.locale = locale
        _files = State(initialValue: initialFiles)
    }

    private var device: DeviceSpec.Device { viewModel.viewState.device }
    private var display: ScreenshotDisplayType { device.displayType }
    /// The set's 10 places are shared by iPhone Duo's two displays.
    private var count: Int { viewModel.ownCount(locale: locale.code, displayType: display) }
    private var deviceCount: Int { viewModel.deviceCount(locale: locale.code, device: device) }
    private var room: Int { max(0, ScreenshotHandSet.capacity - count) }
    private var ownCount: Int { viewModel.ownLocales(on: display).count }

    /// Each file's check against the device in view, in order.
    private var checks: [ScreenshotHandChosenFile.ID: ScreenshotHandFileCheck] {
        Dictionary(zip(files.map(\.id), viewModel.handFileChecks(files)), uniquingKeysWith: { first, _ in first })
    }

    /// The files that go: the first ones that fit, as many as there's room.
    private func taken(_ checks: [ScreenshotHandChosenFile.ID: ScreenshotHandFileCheck]) -> [ScreenshotHandChosenFile.ID] {
        Array(files.filter { checks[$0.id]?.fits == true }.prefix(room).map(\.id))
    }

    var body: some View {
        let checks = checks
        let taken = taken(checks)
        ScreenshotHandSheetLayout(
            viewModel: viewModel,
            title: String(localized: "Add Screenshots"),
            subtitle: String(
                localized: "\(locale.name) · \(device.spec.name) · \(deviceCount) of \(ScreenshotHandSet.capacity), room for \(room)",
                comment: "kind:description · Add Screenshots"
            ),
            okTitle: taken.isEmpty ? String(localized: "Add") : String(localized: "Add \(taken.count)"),
            isOKDisabled: taken.isEmpty
        ) {
            if files.isEmpty {
                dropZone
            } else {
                list(taken: Set(taken), checks: checks)
                ScreenshotHandScopeOptions(label: String(localized: "Add them to"), options: [
                    .init(scope: .one, title: String(localized: "Only \(locale.name)"), detail: String(localized: "After its last screenshot.")),
                    .init(scope: .every, title: String(localized: "Every language with its own screenshots (\(ownCount))"),
                          detail: String(localized: "The same images, after each language’s last screenshot."), isDisabled: ownCount < 1),
                ], selection: $scope)
                ScreenshotHandNote(text: count == 0
                    ? String(localized: "They become \(locale.name)’s own screenshots. Select one afterwards to move it.")
                    : String(localized: "They go after screenshot \(count). Select one afterwards to move it."))
            }
        } onOK: {
            let chosen = files.filter { taken.contains($0.id) }
            viewModel.handSheet = nil
            Task { await viewModel.addHand(chosen, scope: scope) }
        }
        .dropDestination(for: URL.self) { urls, _ in
            let dropped = ScreenshotHandDrop.files(from: urls)
            files += dropped
            return !dropped.isEmpty
        } isTargeted: { isTargeted = $0 }
        .accessibilityIdentifier("screenshots.hand.addSheet")
    }

    /// "iPhone 6.9″ takes 1320 × 2868, 1290 × 2796 or 1260 × 2736."; on
    /// Apple Watch with the size every language uses.
    private var sizeHint: String {
        let spec = device.spec
        if spec.sameSizeInEveryLanguage, let size = WatchSizeRule.sizeInUse(viewModel.watchSizesInUse(locale: locale.code)) {
            return String(
                localized: "\(spec.name) takes one size in every language: \(size.title).",
                comment: "kind:description · Add Screenshots on Apple Watch"
            )
        }
        return String(localized: "\(spec.name) takes \(spec.acceptedSizesTitle).", comment: "kind:description · Add Screenshots")
    }

    private var dropZone: some View {
        Button(action: choose) {
            VStack(spacing: Spacing.xSmall) {
                Image(systemName: "square.and.arrow.up")
                    .font(.title2.weight(.semibold))
                Text("Drop PNG or JPEG files here")
                    .font(.body.weight(.semibold))
                Text("or click to choose them. \(sizeHint)")
                    .font(.callout)
                    .foregroundStyle(Palette.label2)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, minHeight: 150)
            .background(isTargeted ? Palette.accentTint : Palette.fill1, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .strokeBorder(Palette.label3, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("screenshots.hand.add.drop")
    }

    private func list(taken: Set<ScreenshotHandChosenFile.ID>, checks: [ScreenshotHandChosenFile.ID: ScreenshotHandFileCheck]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(files) { file in
                Divider()
                HStack(spacing: Spacing.medium) {
                    ScreenshotHandChosenImage(file: file, width: 26, height: 48)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(file.fileName)
                            .font(.callout.weight(.semibold))
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Text(file.pixelSize?.title ?? String(localized: "Not an image"))
                            .font(.subheadline)
                            .monospacedDigit()
                            .foregroundStyle(Palette.label2)
                        // Why it's refused, saying the sizes the device takes.
                        if let problem = checks[file.id]?.problem(fileName: file.fileName, device: device) {
                            Text(problem)
                                .atlasTextStyle(.subheadline)
                                .foregroundStyle(Palette.label2)
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("screenshots.hand.add.problem")
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    let status = status(of: file, check: checks[file.id], taken: taken)
                    Pill(text: status.title, style: status.isReady ? .accent : .danger)
                        .fixedSize()
                }
                .padding(.vertical, Spacing.xSmall)
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("screenshots.hand.add.file")
            }
            Button("Add More Files…", action: choose)
                .controlSize(.regular)
                .padding(.top, Spacing.xSmall)
                .accessibilityIdentifier("screenshots.hand.add.more")
        }
    }

    private func status(
        of file: ScreenshotHandChosenFile,
        check: ScreenshotHandFileCheck?,
        taken: Set<ScreenshotHandChosenFile.ID>
    ) -> (title: String, isReady: Bool) {
        let check = check ?? ScreenshotHandFileCheck(file, device: device)
        guard check.fits else { return (check.shortTitle, false) }
        return taken.contains(file.id) ? (check.shortTitle, true) : (String(localized: "Over 10 · skipped"), false)
    }

    private func choose() {
        if let chosen = ScreenshotHandFilePanel.chooseFiles(device: device, language: locale.name, multiple: true) {
            files += chosen
        }
    }
}
