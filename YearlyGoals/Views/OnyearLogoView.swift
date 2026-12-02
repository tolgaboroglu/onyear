import SwiftUI

/// Brand wordmark where the leading "O" is a live progress ring
/// that fills and deepens in tone as the year's goals are completed.
struct OnyearLogoView: View {
    let progress: Double
    var fontSize: CGFloat = 20

    @Environment(\.colorScheme) private var colorScheme

    private var clampedProgress: Double {
        min(1.0, max(0.0, progress))
    }

    private var ringSize: CGFloat {
        fontSize * 0.84
    }

    private var strokeWidth: CGFloat {
        max(2.6, fontSize * 0.145)
    }

    /// Deepens from soft sky-cobalt (0%) to rich deep cobalt/navy-indigo (100%) in light mode,
    /// and from pale ice-blue to vivid royal-cobalt in dark mode so it always stays crisp and legible.
    private var activeRingColor: Color {
        let t = clampedProgress
        if colorScheme == .dark {
            // Soft cool blue -> deep luminous cobalt
            let r = 0.58 - (0.30 * t)
            let g = 0.72 - (0.28 * t)
            let b = 0.98 - (0.04 * t)
            return Color(red: r, green: g, blue: b)
        } else {
            // Pale slate-blue -> deep midnight cobalt
            let r = 0.48 - (0.38 * t)
            let g = 0.59 - (0.41 * t)
            let b = 0.86 - (0.32 * t)
            return Color(red: r, green: g, blue: b)
        }
    }

    private var trackColor: Color {
        if colorScheme == .dark {
            return Color.white.opacity(0.18 + 0.08 * clampedProgress)
        } else {
            return Color(red: 0.15, green: 0.25, blue: 0.55).opacity(0.15 + 0.08 * clampedProgress)
        }
    }

    var body: some View {
        HStack(alignment: .center, spacing: 1.5) {
            ZStack {
                Circle()
                    .stroke(trackColor, lineWidth: strokeWidth)

                if clampedProgress > 0 {
                    Circle()
                        .trim(from: 0, to: clampedProgress)
                        .stroke(
                            activeRingColor,
                            style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                } else {
                    // Subtle top-point indicator so the O always reads clearly as a ring logo even at 0%
                    Circle()
                        .trim(from: 0, to: 0.06)
                        .stroke(
                            activeRingColor.opacity(0.75),
                            style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                }
            }
            .frame(width: ringSize, height: ringSize)
            .offset(y: 0.5)
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: clampedProgress)

            Text("nyear")
                .font(.system(size: fontSize, weight: .bold, design: .rounded))
                .tracking(-0.3)
                .foregroundStyle(.primary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Onyear")
    }
}
