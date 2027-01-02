//
//  DeviceCaptureSheets.swift
//  Atlas
//

import SwiftUI

/// Import Captures…'s sheets on the page that opened it: Choose one size
/// and the files in one sheet whose content changes, and the caption's.
struct DeviceCaptureSheets: ViewModifier {
    @Bindable var viewModel: ScreenshotsViewModel

    func body(content: Content) -> some View {
        @Bindable var model = viewModel.deviceCaptures
        content
            .sheet(item: $model.step) { step in
                DeviceCaptureSheet(model: model, step: step)
            }
    }
}
