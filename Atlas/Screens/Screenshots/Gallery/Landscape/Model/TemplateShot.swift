//
//  TemplateShot.swift
//  Atlas
//

import Foundation

/// One screenshot a landscape preview shows: a template's layout with the
/// app's own capture and caption, or with the drawn example's.
struct TemplateShot: Hashable, Identifiable, Sendable {
    var job: RenderJob
    /// The caption's headline, as the preview says it.
    var headline: String
    /// The window is the drawn example: the app has no captures yet.
    var isExample: Bool

    var id: RenderKey { job.key }

    /// Width ÷ height.
    var aspect: CGFloat {
        let size = job.layout.canvas.pixelSize
        return CGFloat(size.width) / CGFloat(max(size.height, 1))
    }
}
