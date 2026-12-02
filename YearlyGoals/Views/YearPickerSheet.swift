import SwiftUI

enum SavedYearsStore {
    static func parse(_ raw: String) -> Set<Int> {
        let values = raw
            .split(separator: ",")
            .compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            .filter { (2000...2100).contains($0) }
        return Set(values)
    }

    static func encode(_ years: Set<Int>) -> String {
        years
            .filter { (2000...2100).contains($0) }
            .sorted()
            .map(String.init)
            .joined(separator: ",")
    }
}

struct YearPickerSheet: View {
    @Environment(\.dismiss) private var dismiss

    @Binding var selectedYear: Int
    let allGoals: [YearlyGoal]

    @AppStorage("savedCustomYears") private var savedYearsRaw: String = ""
    @State private var customYear: Int

    init(selectedYear: Binding<Int>, allGoals: [YearlyGoal]) {
        self._selectedYear = selectedYear
        self.allGoals = allGoals
        let defaultNext = max(YearHelpers.defaultYear() + 3, selectedYear.wrappedValue + 1)
        self._customYear = State(initialValue: min(2100, defaultNext))
    }

    private var savedCustomYears: Set<Int> {
        SavedYearsStore.parse(savedYearsRaw)
    }

    private var defaultYears: Set<Int> {
        let base = YearHelpers.defaultYear()
        return Set([base - 1, base, base + 1, base + 2])
    }

    private var yearsToShow: [Int] {
        var set = defaultYears
        set.insert(selectedYear)
        set.formUnion(savedCustomYears)
        for goal in allGoals {
            set.insert(goal.year)
        }
        return set.sorted()
    }

    private func addSavedYear(_ year: Int) {
        var updated = savedCustomYears
        updated.insert(year)
        savedYearsRaw = SavedYearsStore.encode(updated)
    }

    private func removeSavedYearIfAllowed(_ year: Int) {
        let hasGoals = allGoals.contains { $0.year == year }
        guard !hasGoals, !defaultYears.contains(year), year != selectedYear else { return }
        var updated = savedCustomYears
        updated.remove(year)
        savedYearsRaw = SavedYearsStore.encode(updated)
    }

    var body: some View {
        NavigationStack {
            List {
                Section(L10n.string("year_picker.your_years")) {
                    ForEach(yearsToShow, id: \.self) { year in
                        let yearGoals = allGoals.filter { $0.year == year }
                        let completed = yearGoals.filter(\.effectiveIsCompleted).count
                        let progress: Double = yearGoals.isEmpty
                            ? 0
                            : yearGoals.reduce(0.0) { $0 + $1.progress } / Double(yearGoals.count)
                        let canDelete = yearGoals.isEmpty && !defaultYears.contains(year) && year != selectedYear

                        Button {
                            selectedYear = year
                            dismiss()
                        } label: {
                            HStack(spacing: 14) {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(spacing: 8) {
                                        Text(String(year))
                                            .font(.title3.weight(.bold))
                                            .monospacedDigit()
                                            .foregroundStyle(.primary)

                                        if year == YearHelpers.defaultYear() {
                                            Text(L10n.string("year_picker.featured_badge"))
                                                .font(.caption2.weight(.semibold))
                                                .foregroundStyle(AppPalette.accent)
                                                .padding(.horizontal, 7)
                                                .padding(.vertical, 2)
                                                .background(AppPalette.accent.opacity(0.14), in: Capsule())
                                        }
                                    }

                                    if yearGoals.isEmpty {
                                        Text(L10n.string("year_picker.no_goals_yet"))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    } else {
                                        Text(L10n.format("year_picker.summary", completed, yearGoals.count))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }

                                Spacer()

                                if !yearGoals.isEmpty {
                                    Text("\(Int((progress * 100).rounded()))%")
                                        .font(.subheadline.weight(.semibold))
                                        .monospacedDigit()
                                        .foregroundStyle(progress >= 1.0 ? AppPalette.success : .secondary)
                                }

                                if year == selectedYear {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(AppPalette.accent)
                                        .font(.title3)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            if canDelete {
                                Button(role: .destructive) {
                                    withAnimation {
                                        removeSavedYearIfAllowed(year)
                                    }
                                } label: {
                                    Label(L10n.string("action.delete"), systemImage: "trash")
                                }
                            }
                        }
                    }
                }

                Section(L10n.string("year_picker.custom_section")) {
                    HStack {
                        Text(L10n.string("year_picker.choose_any"))
                        Spacer()
                        Picker("", selection: $customYear) {
                            ForEach(2000...2100, id: \.self) { year in
                                Text(String(year))
                                    .monospacedDigit()
                                    .tag(year)
                            }
                        }
                        .pickerStyle(.menu)
                        .labelsHidden()
                        .tint(AppPalette.accent)
                    }

                    Stepper(value: $customYear, in: 2000...2100) {
                        HStack {
                            Text(String(customYear))
                                .font(.headline.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(AppPalette.accent)
                            Spacer()
                        }
                    }

                    Button {
                        withAnimation {
                            addSavedYear(customYear)
                        }
                        if customYear < 2100 {
                            customYear += 1
                        }
                    } label: {
                        HStack {
                            Spacer()
                            Label(
                                L10n.format("year_picker.add_to_list", String(customYear)),
                                systemImage: "plus.circle"
                            )
                            .fontWeight(.medium)
                            Spacer()
                        }
                    }

                    Button {
                        addSavedYear(customYear)
                        selectedYear = customYear
                        dismiss()
                    } label: {
                        HStack {
                            Spacer()
                            Text(L10n.format("year_picker.open_year", String(customYear)))
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle(L10n.string("year_picker.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.string("action.done")) {
                        dismiss()
                    }
                }
            }
        }
    }
}
