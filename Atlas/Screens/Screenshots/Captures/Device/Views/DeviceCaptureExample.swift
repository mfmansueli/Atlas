//
//  DeviceCaptureExample.swift
//  Atlas
//

import SwiftUI

/// A drawn capture for the page before there's a real one: shapes only, no
/// words, so nothing in it has to be read or translated.
struct DeviceCaptureExample: View {
    enum Style {
        case watch
        /// Apple Vision Pro: the app's window in a room.
        case room
        /// The same, in the window Atlas puts it in, under a caption.
        case framedRoom
    }

    let style: Style

    var body: some View {
        switch style {
        case .watch: watch
        case .room: room.frame(width: Metrics.captureFlowWidthVision, height: Metrics.captureFlowHeightVision).clipShape(pictureShape)
        case .framedRoom: framedRoom
        }
    }

    private var pictureShape: RoundedRectangle { RoundedRectangle(cornerRadius: Radius.banner, style: .continuous) }

    private var watch: some View {
        ZStack {
            Color.black
            Circle()
                .stroke(Palette.ok.opacity(0.3), lineWidth: 7)
                .padding(Spacing.medium)
            Circle()
                .trim(from: 0, to: 0.7)
                .stroke(Palette.ok, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .padding(Spacing.medium)
            VStack(spacing: Spacing.xxSmall) {
                Capsule().fill(.white).frame(width: 34, height: 7)
                Capsule().fill(.white.opacity(0.45)).frame(width: 20, height: 4)
            }
        }
        .frame(width: Metrics.captureFlowWidthWatch, height: Metrics.captureFlowHeightWatch)
        .clipShape(RoundedRectangle(cornerRadius: Metrics.captureFlowRadiusWatch, style: .continuous))
    }

    private var room: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            ZStack {
                LinearGradient(colors: [Palette.accent.opacity(0.35), Palette.accent.opacity(0.75)], startPoint: .top, endPoint: .bottom)
                VStack(alignment: .leading, spacing: width * 0.03) {
                    Capsule().fill(.white).frame(width: width * 0.2, height: width * 0.03)
                    Capsule().fill(.white.opacity(0.6)).frame(width: width * 0.3, height: width * 0.015)
                    HStack(spacing: width * 0.02) {
                        ForEach(0..<3, id: \.self) { index in
                            Circle().fill(.white.opacity(index == 1 ? 1 : 0.5)).frame(width: width * 0.05)
                        }
                    }
                }
                .padding(width * 0.04)
                .background(.white.opacity(0.3), in: RoundedRectangle(cornerRadius: width * 0.03, style: .continuous))
            }
        }
        .background(Palette.raised)
    }

    private var framedRoom: some View {
        ZStack {
            Palette.raised
            Palette.accentTint
            VStack(spacing: Spacing.small) {
                Capsule()
                    .fill(Palette.label)
                    .frame(width: 96, height: 7)
                    .padding(.top, Spacing.medium)
                room
                    .clipShape(UnevenRoundedRectangle(topLeadingRadius: Radius.menuRow, topTrailingRadius: Radius.menuRow, style: .continuous))
                    .padding(.horizontal, Spacing.xxLarge)
            }
        }
        .frame(width: Metrics.captureFlowWidthVision, height: Metrics.captureFlowHeightVision)
        .clipShape(pictureShape)
        .overlay { pictureShape.strokeBorder(Palette.separator2, lineWidth: 0.5) }
    }
}

#Preview {
    HStack(spacing: Spacing.xLarge) {
        DeviceCaptureExample(style: .watch)
        DeviceCaptureExample(style: .room)
        DeviceCaptureExample(style: .framedRoom)
    }
    .padding()
}
