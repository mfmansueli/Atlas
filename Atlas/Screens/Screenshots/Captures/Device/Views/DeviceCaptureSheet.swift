//
//  DeviceCaptureSheet.swift
//  Atlas
//

import SwiftUI
import UniformTypeIdentifiers

/// The sheet of Import Captures…: Choose one size when Apple Watch files
/// have several, then the files. Choose Other Files… reads other ones into
/// the same sheet.
struct DeviceCaptureSheet: View {
    @Bindable var model: DeviceCapturesViewModel
    let step: DeviceCapturesViewModel.Step

    @State private var isChoosing = false

    var body: some View {
        Group {
            switch step {
            case let .size(choice):
                DeviceCaptureSizeView(model: model, choice: choice)
            case let .files(content):
                DeviceCaptureImportView(model: model, content: content) { isChoosing = true }
            }
        }
        .fileImporter(isPresented: $isChoosing, allowedContentTypes: [.png, .jpeg, .folder], allowsMultipleSelection: true) { result in
            guard case let .success(urls) = result else { return }
            Task { await model.open(urls, securityScoped: true) }
        }
    }
}
