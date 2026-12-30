import Foundation

/// The banner over the Sets matrix: renders failing their checks, naming
/// the first one. What the version lets change is the version bar's.
struct ScreenshotsBannerContent: Hashable, Sendable {
    let title: String
    let message: String
    let first: ScreenshotCellKey
}
