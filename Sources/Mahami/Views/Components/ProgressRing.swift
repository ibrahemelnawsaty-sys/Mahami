import SwiftUI

/// A circular progress indicator with the percentage in the middle.
struct ProgressRing: View {
    /// From 0 to 1. Values outside that range are clamped.
    let progress: Double
    var lineWidth: CGFloat = 10

    private var clampedProgress: Double {
        min(max(progress, 0), 1)
    }

    var body: some View {
        ZStack {
            // A stroke is centered on its path, so the circles are inset by
            // half the line width to keep the ring inside the view's frame.
            Circle()
                .stroke(Theme.accent.opacity(0.18), lineWidth: lineWidth)
                .padding(lineWidth / 2)

            Circle()
                .trim(from: 0, to: clampedProgress)
                .stroke(Theme.accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .padding(lineWidth / 2)

            percentage
                .font(.system(.callout, design: .rounded).weight(.semibold))
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
                .padding(lineWidth + 6)
        }
        .animation(.snappy, value: clampedProgress)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(loc: "progress.accessibilityLabel"))
        .accessibilityValue(percentage)
    }

    private var percentage: Text {
        Text(clampedProgress, format: .percent.precision(.fractionLength(0)))
    }
}
