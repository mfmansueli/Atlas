//
//  CapturesView.swift
//  Atlas
//

import SwiftUI
import UniformTypeIdentifiers

/// The Captures tab: the drop zone before any import, the matching step
/// while one is open, the coverage after. Import More… on Apple Watch and
/// Apple Vision Pro opens their own sheet (`DeviceCaptureSheets`).
struct CapturesView: View {
    @Bindable var viewModel: ScreenshotsViewModel

    private var captures: CapturesViewModel { viewModel.captures }

    var body: some View {
        @Bindable var captures = captures
        VStack(spacing: 0) {
            if let message = captures.errorMessage {
                Banner(kind: .warning, title: message) {
                    Button {
                        captures.errorMessage = nil
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .buttonStyle(.borderless)
                    .accessibilityLabel(Text("Dismiss"))
                }
                .accessibilityIdentifier("captures.error")
            }
            content
        }
        .fileImporter(
            isPresented: $captures.isImporterPresented, allowedContentTypes: contentTypes, allowsMultipleSelection: true
        ) { result in
            guard case let .success(urls) = result else { return }
            Task { await captures.scan(urls, securityScoped: true) }
        }
        .modifier(DeviceCaptureSheets(viewModel: viewModel))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("captures.root")
    }

    /// Xcode results only where the matching step reads them.
    private var contentTypes: [UTType] {
        viewModel.usesDeviceCaptures ? [.folder, .png, .jpeg] : [.folder, .png, .package]
    }

    @ViewBuilder
    private var content: some View {
        if let session = captures.session {
            CaptureMatchingView(captures: captures, session: session)
        } else if let coverage = captures.coverage {
            CaptureCoverageView(viewModel: viewModel, coverage: coverage)
        } else {
            CaptureDropZoneView(captures: captures)
        }
    }
}
