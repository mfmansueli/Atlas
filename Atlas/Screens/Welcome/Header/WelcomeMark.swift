//
//  WelcomeMark.swift
//  Atlas
//

import SwiftUI

/// The app icon's mark, alive: `WelcomeMarkDrawing` draws it from
/// `AtlasMarkGeometry` on the icon's 1024-unit square, where
/// `WelcomeMotion` places it. At rest (time 0, and Reduce Motion) it is
/// the icon.
struct WelcomeMark: View {
    let motion: WelcomeMotion

    var body: some View {
        Canvas { context, size in
            context.withCGContext { cgContext in
                let scale = min(size.width, size.height) / AtlasMarkGeometry.canvas
                cgContext.translateBy(x: size.width / 2, y: size.height / 2)
                cgContext.scaleBy(x: scale, y: scale)
                WelcomeMarkDrawing.draw(motion, in: cgContext)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text("Atlas: a globe with a band orbiting it", comment: "kind:accessibility-label"))
        .accessibilityAddTraits(.isImage)
    }
}

#Preview {
    TimelineView(.animation) { context in
        WelcomeMark(motion: WelcomeMotion(time: context.date.timeIntervalSinceReferenceDate))
            .frame(width: 300, height: 300)
            .padding(60)
            .background(LinearGradient(colors: WelcomeHeader.gradient, startPoint: .top, endPoint: .bottom))
    }
}
