import SwiftUI

struct YearProgressCard: View {
    let year: Int
    let goals: [YearlyGoal]
    let onTapYear: () -> Void

    private var completedCount: Int {
        goals.filter(\.effectiveIsCompleted).count
    }

    private var remainingCount: Int {
        max(0, goals.count - completedCount)
    }

    private var overallProgress: Double {
        guard !goals.isEmpty else { return 0 }
        let total = goals.reduce(0.0) { $0 + $1.progress }
        return total / Double(goals.count)
    }

    private var percentageText: String {
        "\(Int((overallProgress * 100).rounded()))%"
    }

    private var heroTopColor: Color {
        let t = overallProgress
        return Color(
            red: 0.24 - (0.14 * t),
            green: 0.42 - (0.24 * t),
            blue: 0.90 - (0.34 * t)
        )
    }

    private var heroBottomColor: Color {
        let t = overallProgress
        return Color(
            red: 0.14 - (0.09 * t),
            green: 0.24 - (0.15 * t),
            blue: 0.62 - (0.32 * t)
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .center, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Button(action: onTapYear) {
                        HStack(spacing: 6) {
                            Text(String(year))
                                .font(.system(size: 40, weight: .bold, design: .rounded))
                                .monospacedDigit()
                            Image(systemName: "chevron.down.circle.fill")
                                .font(.title3)
                                .symbolRenderingMode(.hierarchical)
                        }
                        .foregroundStyle(.white)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(L10n.string("accessibility.select_year"))

                    Text(YearHelpers.yearStatusSummary(for: year))
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.84))
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                ZStack {
                    Circle()
                        .stroke(.white.opacity(0.22), lineWidth: 8)

                    Circle()
                        .trim(from: 0, to: overallProgress)
                        .stroke(
                            .white,
                            style: StrokeStyle(lineWidth: 8, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.55, dampingFraction: 0.8), value: overallProgress)

                    Text(percentageText)
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                }
                .frame(width: 72, height: 72)
                .accessibilityLabel(L10n.format("accessibility.overall_progress", percentageText))
            }

            HStack(spacing: 10) {
                statPill(
                    value: "\(completedCount)/\(goals.count)",
                    label: L10n.string("stats.completed")
                )
                statPill(
                    value: "\(remainingCount)",
                    label: L10n.string("stats.active")
                )
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [heroTopColor, heroBottomColor],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: heroTopColor.opacity(0.28), radius: 14, x: 0, y: 8)
                .animation(.easeInOut(duration: 0.45), value: overallProgress)
        )
    }

    private func statPill(value: String, label: String) -> some View {
        HStack(spacing: 6) {
            Text(value)
                .font(.subheadline.weight(.bold))
                .monospacedDigit()
            Text(label)
                .font(.caption)
                .opacity(0.85)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(.white.opacity(0.15), in: Capsule())
    }
}
