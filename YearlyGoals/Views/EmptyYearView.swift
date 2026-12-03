import SwiftUI

struct StarterGoalTemplate: Identifiable {
    let id = UUID()
    let titleKey: String
    let category: GoalCategory
    let kind: GoalKind
    let targetValue: Int
    let unitKey: String?

    var localizedTitle: String { L10n.string(titleKey) }
    var localizedUnit: String { unitKey.map { L10n.string($0) } ?? "" }
}

struct EmptyYearView: View {
    let year: Int
    let onAddCustom: () -> Void
    let onSelectTemplate: (StarterGoalTemplate) -> Void

    private let templates: [StarterGoalTemplate] = [
        StarterGoalTemplate(
            titleKey: "template.read_books",
            category: .learning,
            kind: .measurable,
            targetValue: 12,
            unitKey: "template.unit.books"
        ),
        StarterGoalTemplate(
            titleKey: "template.exercise",
            category: .health,
            kind: .measurable,
            targetValue: 100,
            unitKey: "template.unit.workouts"
        ),
        StarterGoalTemplate(
            titleKey: "template.new_skill",
            category: .career,
            kind: .checklist,
            targetValue: 1,
            unitKey: nil
        )
    ]

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 10) {
                ZStack {
                    Circle()
                        .stroke(AppPalette.accent.opacity(0.20), lineWidth: 7)
                    Circle()
                        .trim(from: 0, to: 0.28)
                        .stroke(
                            AppPalette.accent,
                            style: StrokeStyle(lineWidth: 7, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                }
                .frame(width: 48, height: 48)
                .padding(.top, 12)

                Text(L10n.format("empty.title", String(year)))
                    .font(.title3.weight(.bold))
                    .multilineTextAlignment(.center)

                #if os(macOS)
                Text(L10n.string("empty.mac.subtitle"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                #else
                Text(L10n.string("empty.subtitle"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
                #endif
            }

            Button(action: onAddCustom) {
                HStack(spacing: 8) {
                    Image(systemName: "plus")
                        .font(.headline.weight(.bold))
                    Text(L10n.string("empty.add_first"))
                        .font(.headline)
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(AppPalette.accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 10) {
                Text(L10n.string("empty.quick_ideas"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                ForEach(templates) { template in
                    Button {
                        onSelectTemplate(template)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: template.category.systemImage)
                                .font(.subheadline)
                                .foregroundStyle(template.category.tintColor)
                                .frame(width: 30, height: 30)
                                .background(template.category.tintColor.opacity(0.14), in: Circle())

                            VStack(alignment: .leading, spacing: 2) {
                                Text(template.localizedTitle)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.primary)
                                if template.kind == .measurable {
                                    Text("0 / \(template.targetValue) \(template.localizedUnit)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }

                            Spacer()

                            Image(systemName: "plus.circle")
                                .font(.title3)
                                .foregroundStyle(AppPalette.accent)
                        }
                        .padding(12)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(AppPalette.cardBackground)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.top, 6)
        }
        .padding(.vertical, 12)
    }
}
