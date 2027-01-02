//
//  ProductPageVideoCheck.swift
//  Atlas
//

import Foundation

/// Choose App Previews…' check: a set takes 1 to 3 videos, each the exact
/// size App Store Connect takes for the device (iPhone 6.9″ 886 × 1920,
/// iPad 13″ 1200 × 1600, upright or turned), 15 to 30 seconds long, at most
/// 500 MB, in H.264 or ProRes 422 HQ at up to 30 frames per second with
/// stereo sound: Apple takes the upload without sound and fails it while
/// processing. Every problem is said at once, each with its fix. A product
/// page's and the version's App Previews by hand (Screenshots) share it.
enum ProductPageVideoCheck {
    /// A little over or under is the container rounding, not the video.
    private static let tolerance = 0.05

    /// The video types App Store Connect takes.
    static let fileExtensions: Set<String> = ["mov", "mp4", "m4v"]

    static func problems(_ videos: [ProductPageChosenVideo], device: ProductPageDevice) -> [String] {
        problems(videos, displayType: device.displayType)
    }

    /// The same for a set that already holds `kept` App Previews: the new
    /// ones go beside them, and a file that isn't MOV, MP4 or M4V is refused.
    static func problems(_ videos: [ProductPageChosenVideo], displayType: ScreenshotDisplayType, kept: Int) -> [String] {
        var problems: [String] = []
        let limit = ProductPageMedia.appPreviews.limit
        if kept > 0, kept + videos.count > limit {
            problems.append(String(localized: "The set has \(kept) and you chose \(videos.count). A set takes up to 3.", comment: "kind:error"))
        }
        let readable = videos.filter { video in
            guard fileExtensions.contains(URL(fileURLWithPath: video.fileName).pathExtension.lowercased()) else {
                problems.append(String(localized: "“\(video.fileName)” isn’t a MOV, MP4 or M4V video Atlas can read."))
                return false
            }
            return true
        }
        return problems + Self.problems(readable, displayType: displayType)
    }

    private static func problems(_ videos: [ProductPageChosenVideo], displayType: ScreenshotDisplayType) -> [String] {
        var problems: [String] = []
        let limit = ProductPageMedia.appPreviews.limit
        if videos.count > limit {
            problems.append(String(localized: "\(videos.count) App Previews chosen. A set takes up to 3."))
        }
        guard let spec = AppPreviewSpec.spec(for: displayType, landscape: false) else { return problems }
        let size = "\(spec.pixelSize.width) × \(spec.pixelSize.height)"
        for video in videos {
            guard let pixels = video.pixelSize, let seconds = video.seconds else {
                problems.append(String(localized: "“\(video.fileName)” isn’t a MOV, MP4 or M4V video Atlas can read."))
                continue
            }
            if !spec.accepts(pixels) {
                // Pixels are never grouped ("1080", not "1.080").
                let shown = "\(pixels.width) × \(pixels.height)"
                problems.append(spec.takesTurned
                    ? String(localized: "“\(video.fileName)” is \(shown). \(displayType.title) takes \(size), upright or turned.")
                    : String(localized: "“\(video.fileName)” is \(shown). \(displayType.title) takes \(size).", comment: "kind:error"))
            }
            if seconds < spec.minimumSeconds - tolerance || seconds > spec.maximumSeconds + tolerance {
                let shown = seconds.formatted(.number.precision(.fractionLength(0...1)))
                problems.append(String(localized: "“\(video.fileName)” is \(shown) seconds long. An App Preview is 15 to 30 seconds."))
            }
            if Int64(video.data.count) > spec.maximumBytes {
                problems.append(String(localized: "“\(video.fileName)” is over 500 MB, the most App Store Connect takes."))
            }
            problems += formatProblems(video, spec: spec)
        }
        return problems
    }

    /// Its codec, frame rate and sound, each with its fix.
    private static func formatProblems(_ video: ProductPageChosenVideo, spec: AppPreviewSpec) -> [String] {
        var problems: [String] = []
        if video.codec == .other {
            problems.append(String(localized: "“\(video.fileName)” isn’t H.264 or ProRes 422 HQ. Export it as one of them.", comment: "kind:error"))
        }
        if let rate = video.framesPerSecond, rate > Double(spec.framesPerSecond) + 0.5 {
            let shown = rate.formatted(.number.precision(.fractionLength(0)))
            problems.append(String(localized: "“\(video.fileName)” plays at \(shown) frames per second. Export it at 30 or fewer.", comment: "kind:error"))
        }
        switch video.audioChannels {
        case nil, 2: break
        case 0:
            problems.append(String(localized: "“\(video.fileName)” has no sound track. Export it with stereo sound, even a silent one.", comment: "kind:error"))
        default:
            problems.append(String(localized: "“\(video.fileName)” isn’t in stereo. Export it with stereo sound.", comment: "kind:error"))
        }
        return problems
    }
}
