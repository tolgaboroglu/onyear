import SwiftUI

struct GoalRowCard: View {
    let goal: YearlyGoal
    let onToggle: () -> Void
    let onIncrement: () -> Void
    let onDecrement: () -> Void
    let onTap: () -> Void

    @State private var feedbackTrigger = 0

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Button {
                feedbackTrigger += 1
                withAnimation(.spring(response: 0.35, dampingFraction: 0.72)) {
                    onToggle()
                }
            } label: {
                ZStack {
                    Circle()
                        .strokeBorder(
                            goal.effectiveIsCompleted ? AppPalette.success : Color.secondary.opacity(0.35),
                            lineWidth: 2
                        )
                        .background(
                            Circle()
                                .fill(goal.effectiveIsCompleted ? AppPalette.success : Color.clear)
                        )
                        .frame(width: 26, height: 26)

                    if goal.effectiveIsCompleted {
                        Image(systemName: "checkmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .padding(.top, 2)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.impact(flexibility: .soft), trigger: feedbackTrigger)
            .accessibilityLabel(
                goal.effectiveIsCompleted
                    ? L10n.string("accessibility.mark_incomplete")
                    : L10n.string("accessibility.mark_complete")
            )

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(goal.title)
                        .font(.body.weight(.semibold))
                        .strikethrough(goal.effectiveIsCompleted, color: .secondary)
                        .foregroundStyle(goal.effectiveIsCompleted ? .secondary : .primary)
                        .fixedSize(horizontal: false, vertical: true)

                    Spacer(minLength: 4)
                }

                if !goal.notes.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Text(goal.notes)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                if goal.kind == .measurable {
                    measurableSection
                }

                HStack(spacing: 6) {
                    Label(goal.category.localizedTitle, systemImage: goal.category.systemImage)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(goal.category.tintColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(goal.category.tintColor.opacity(0.12), in: Capsule())

                    if !goal.effectiveIsCompleted, let reminderText = goal.formattedReminderSummary {
                        Label(reminderText, systemImage: "bell.fill")
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(.tertiarySystemFill), in: Capsule())
                            .lineLimit(1)
                    }

                    Spacer()
                }
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: onTap)
        }
        .padding(.vertical, 6)
    }

    private var measurableSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.16))
                    Capsule()
                        .fill(goal.effectiveIsCompleted ? AppPalette.success : goal.category.tintColor)
                        .frame(width: max(0, proxy.size.width * goal.progress))
                        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: goal.progress)
                }
            }
            .frame(height: 6)

            HStack(spacing: 10) {
                Text(goal.formattedProgressText)
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(goal.effectiveIsCompleted ? AppPalette.success : .secondary)

                Spacer()

                HStack(spacing: 6) {
                    Button {
                        feedbackTrigger += 1
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                            onDecrement()
                        }
                    } label: {
                        Image(systemName: "minus")
                            .font(.caption.weight(.bold))
                            .frame(width: 28, height: 26)
                            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(goal.currentValue <= 0)
                    .opacity(goal.currentValue <= 0 ? 0.35 : 1)
                    .accessibilityLabel(L10n.string("accessibility.decrease_progress"))

                    Button {
                        feedbackTrigger += 1
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.75)) {
                            onIncrement()
                        }
                    } label: {
                        Image(systemName: "plus")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(width: 28, height: 26)
                            .background(
                                goal.effectiveIsCompleted ? AppPalette.success : goal.category.tintColor,
                                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(goal.currentValue >= goal.targetValue)
                    .opacity(goal.currentValue >= goal.targetValue ? 0.45 : 1)
                    .accessibilityLabel(L10n.string("accessibility.increase_progress"))
                }
            }
        }
        .padding(.top, 2)
    }
}
