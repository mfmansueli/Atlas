//
//  DeviceCaptureFile.swift
//  Atlas
//

import Foundation

/// One file of Import Captures: what it becomes, or why it stays out.
struct DeviceCaptureFile: Hashable, Sendable, Identifiable {
    let file: ScreenshotHandChosenFile
    var problem: DeviceCaptureProblem?
    /// Apple Watch: the screenshot it becomes, from 1.
    var number: Int?
    /// Apple Vision Pro: the caption Atlas puts above it, when the set has
    /// one for its place.
    var caption: String?

    var id: UUID { file.id }
    var isReady: Bool { problem == nil }

    /// The line under the name: "Screenshot 1", "Caption: Step into a quiet
    /// place", "No caption yet", "1920 × 1080 px".
    var fact: String {
        if let problem { return problem.fact }
        if let number { return String(localized: "Screenshot \(number)", comment: "kind:label · Import Captures, the screenshot a file becomes") }
        if let caption { return String(localized: "Caption: \(caption)", comment: "kind:label · Import Captures") }
        return String(localized: "No caption yet", comment: "kind:status · Import Captures")
    }

    /// It can be used as it is: Ready. One without a caption can too, but
    /// says what comes next instead.
    var isComplete: Bool { isReady && (number != nil || caption != nil) }

    /// "focus.png, screenshot 1, ready", "dusk.png, wrong size, 1920 by 1080
    /// pixels".
    func accessibilityText(on device: DeviceSpec.Device) -> String {
        var parts = [file.fileName]
        if let problem {
            if problem.isWrongSize, let size = file.pixelSize {
                parts.append(String(localized: "wrong size", comment: "kind:a11y · Import Captures"))
                parts.append(DeviceSpec.spokenPixels(size))
            } else {
                parts.append(problem.fact)
            }
            if let advice = problem.advice(on: device) { parts.append(advice) }
        } else {
            if let number {
                parts.append(String(localized: "screenshot \(number)", comment: "kind:a11y · Import Captures, the screenshot a file becomes"))
            } else {
                parts.append(fact)
            }
            if isComplete { parts.append(String(localized: "ready", comment: "kind:a11y · Import Captures")) }
        }
        return parts.joined(separator: ", ")
    }
}
