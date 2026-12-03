import SwiftData
import SwiftUI

enum GoalStatusFilter: String, CaseIterable, Identifiable {
    case all
    case active
    case completed

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .all: return L10n.string("filter.all")
        case .active: return L10n.string("filter.active")
        case .completed: return L10n.string("filter.completed")
        }
    }
}

#if os(iOS)
struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\YearlyGoal.sortOrder), SortDescriptor(\YearlyGoal.createdAt)])
    private var allGoals: [YearlyGoal]

    @AppStorage("selectedYear") private var storedYear: Int = 0
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @AppStorage("appLanguage") private var appLanguageRaw: String = AppLanguage.system.rawValue

    @State private var statusFilter: GoalStatusFilter = .all
    @State private var selectedCategory: GoalCategory? = nil
    @State private var showNewGoalSheet = false
    @State private var editingGoal: YearlyGoal? = nil
    @State private var showYearPicker = false
    @State private var showSettings = false

    private var activeYear: Int {
        storedYear > 0 ? storedYear : YearHelpers.defaultYear()
    }

    private var activeYearBinding: Binding<Int> {
        Binding(
            get: { activeYear },
            set: { newValue in
                storedYear = newValue
                selectedCategory = nil
            }
        )
    }

    private var goalsForYear: [YearlyGoal] {
        allGoals.filter { $0.year == activeYear }
    }

    private var overallYearProgress: Double {
        guard !goalsForYear.isEmpty else { return 0 }
        let total = goalsForYear.reduce(0.0) { $0 + $1.progress }
        return total / Double(goalsForYear.count)
    }

    private var availableCategories: [GoalCategory] {
        let present = Set(goalsForYear.map(\.category))
        return GoalCategory.allCases.filter { present.contains($0) }
    }

    private var filteredGoals: [YearlyGoal] {
        goalsForYear
            .filter { goal in
                switch statusFilter {
                case .all: return true
                case .active: return !goal.effectiveIsCompleted
                case .completed: return goal.effectiveIsCompleted
                }
            }
            .filter { goal in
                guard let selectedCategory else { return true }
                return goal.category == selectedCategory
            }
            .sorted { lhs, rhs in
                if lhs.effectiveIsCompleted != rhs.effectiveIsCompleted {
                    return !lhs.effectiveIsCompleted
                }
                if lhs.sortOrder != rhs.sortOrder {
                    return lhs.sortOrder < rhs.sortOrder
                }
                return lhs.createdAt > rhs.createdAt
            }
    }

    var body: some View {
        let _ = appLanguageRaw
        NavigationStack {
            List {
                Section {
                    YearProgressCard(
                        year: activeYear,
                        goals: goalsForYear,
                        onTapYear: { showYearPicker = true }
                    )
                    .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                }

                if goalsForYear.isEmpty {
                    Section {
                        EmptyYearView(
                            year: activeYear,
                            onAddCustom: { showNewGoalSheet = true },
                            onSelectTemplate: addFromTemplate
                        )
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 20, trailing: 16))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }
                } else {
                    Section {
                        filterControls
                            .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                    }

                    if filteredGoals.isEmpty {
                        Section {
                            VStack(spacing: 8) {
                                Image(systemName: "line.3.horizontal.decrease.circle")
                                    .font(.title2)
                                    .foregroundStyle(.secondary)
                                Text(L10n.string("filter.no_matches"))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                Button(L10n.string("filter.reset")) {
                                    withAnimation {
                                        statusFilter = .all
                                        selectedCategory = nil
                                    }
                                }
                                .font(.subheadline.weight(.semibold))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 28)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                        }
                    } else {
                        Section {
                            ForEach(filteredGoals) { goal in
                                GoalRowCard(
                                    goal: goal,
                                    onToggle: {
                                        goal.toggleCompletion()
                                        try? modelContext.save()
                                        ReminderManager.syncReminder(for: goal)
                                    },
                                    onIncrement: {
                                        goal.adjustProgress(by: 1)
                                        try? modelContext.save()
                                        ReminderManager.syncReminder(for: goal)
                                    },
                                    onDecrement: {
                                        goal.adjustProgress(by: -1)
                                        try? modelContext.save()
                                        ReminderManager.syncReminder(for: goal)
                                    },
                                    onTap: {
                                        editingGoal = goal
                                    }
                                )
                                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                    Button {
                                        withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) {
                                            goal.toggleCompletion()
                                            try? modelContext.save()
                                            ReminderManager.syncReminder(for: goal)
                                        }
                                    } label: {
                                        Label(
                                            goal.effectiveIsCompleted
                                                ? L10n.string("action.reopen")
                                                : L10n.string("action.complete"),
                                            systemImage: goal.effectiveIsCompleted ? "arrow.uturn.backward" : "checkmark"
                                        )
                                    }
                                    .tint(goal.effectiveIsCompleted ? .orange : AppPalette.success)
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        deleteGoal(goal)
                                    } label: {
                                        Label(L10n.string("action.delete"), systemImage: "trash")
                                    }

                                    Button {
                                        withAnimation {
                                            goal.moveToNextYear()
                                            try? modelContext.save()
                                            ReminderManager.syncReminder(for: goal)
                                        }
                                    } label: {
                                        Label(
                                            L10n.format("action.move_to_year", String(goal.year + 1)),
                                            systemImage: "arrow.right.circle"
                                        )
                                    }
                                    .tint(AppPalette.accent)
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.automatic)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    OnyearLogoView(progress: overallYearProgress, fontSize: 20)
                }

                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showYearPicker = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar")
                            Text(String(activeYear))
                                .monospacedDigit()
                                .fontWeight(.semibold)
                        }
                    }
                }

                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel(L10n.string("settings.title"))

                    Button {
                        showNewGoalSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .fontWeight(.semibold)
                    }
                    .accessibilityLabel(L10n.string("editor.new_title"))
                }
            }
            .onAppear {
                if storedYear == 0 {
                    storedYear = YearHelpers.defaultYear()
                }
            }
            .sheet(isPresented: $showNewGoalSheet) {
                GoalEditorSheet(initialYear: activeYear) { draft in
                    let nextOrder = (allGoals.map(\.sortOrder).max() ?? 0) + 1
                    let goal = YearlyGoal(
                        title: draft.title,
                        notes: draft.notes,
                        year: draft.year,
                        category: draft.category,
                        kind: draft.kind,
                        currentValue: draft.currentValue,
                        targetValue: draft.targetValue,
                        unit: draft.unit,
                        sortOrder: nextOrder,
                        reminderRepeat: draft.reminderRepeat,
                        reminderDate: draft.reminderDate,
                        reminderIntervalHours: draft.reminderIntervalHours
                    )
                    modelContext.insert(goal)
                    try? modelContext.save()
                    ReminderManager.syncReminder(for: goal)
                    if draft.year != activeYear {
                        storedYear = draft.year
                    }
                }
            }
            .sheet(item: $editingGoal) { goal in
                GoalEditorSheet(
                    editingGoal: goal,
                    initialYear: goal.year,
                    onSave: { draft in
                        goal.title = draft.title
                        goal.notes = draft.notes
                        goal.year = draft.year
                        goal.category = draft.category
                        goal.kind = draft.kind
                        goal.targetValue = max(1, draft.targetValue)
                        goal.unit = draft.unit
                        goal.reminderRepeat = draft.reminderRepeat
                        goal.reminderDate = draft.reminderDate
                        goal.reminderIntervalHours = draft.reminderIntervalHours
                        if draft.kind == .measurable {
                            goal.currentValue = min(max(0, draft.currentValue), goal.targetValue)
                            let done = goal.currentValue >= goal.targetValue
                            goal.isCompleted = done
                            goal.completedAt = done ? (goal.completedAt ?? Date()) : nil
                        }
                        try? modelContext.save()
                        ReminderManager.syncReminder(for: goal)
                    },
                    onDelete: {
                        deleteGoal(goal)
                    }
                )
            }
            .sheet(isPresented: $showYearPicker) {
                YearPickerSheet(selectedYear: activeYearBinding, allGoals: allGoals)
            }
            .sheet(isPresented: $showSettings) {
                SettingsSheet(
                    allGoals: allGoals,
                    onReplayOnboarding: {
                        hasCompletedOnboarding = false
                    }
                )
                .presentationDetents([.medium, .large])
            }
        }
    }

    private var filterControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker(L10n.string("filter.status"), selection: $statusFilter) {
                ForEach(GoalStatusFilter.allCases) { filter in
                    Text(filter.localizedTitle).tag(filter)
                }
            }
            .pickerStyle(.segmented)

            if availableCategories.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        categoryChip(
                            title: L10n.string("filter.all_categories"),
                            icon: nil,
                            tint: AppPalette.accent,
                            isSelected: selectedCategory == nil
                        ) {
                            withAnimation { selectedCategory = nil }
                        }

                        ForEach(availableCategories) { category in
                            categoryChip(
                                title: category.localizedTitle,
                                icon: category.systemImage,
                                tint: category.tintColor,
                                isSelected: selectedCategory == category
                            ) {
                                withAnimation {
                                    selectedCategory = selectedCategory == category ? nil : category
                                }
                            }
                        }
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }

    private func categoryChip(
        title: String,
        icon: String?,
        tint: Color,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                if let icon {
                    Image(systemName: icon)
                        .font(.caption2)
                }
                Text(title)
                    .font(.caption.weight(.semibold))
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .foregroundStyle(isSelected ? .white : .primary)
            .background(
                Capsule()
                    .fill(isSelected ? tint : Color(.secondarySystemGroupedBackground))
            )
        }
        .buttonStyle(.plain)
    }

    private func addFromTemplate(_ template: StarterGoalTemplate) {
        let nextOrder = (allGoals.map(\.sortOrder).max() ?? 0) + 1
        let goal = YearlyGoal(
            title: template.localizedTitle,
            year: activeYear,
            category: template.category,
            kind: template.kind,
            currentValue: 0,
            targetValue: template.targetValue,
            unit: template.localizedUnit,
            sortOrder: nextOrder
        )
        withAnimation {
            modelContext.insert(goal)
            try? modelContext.save()
        }
    }

    private func deleteGoal(_ goal: YearlyGoal) {
        let goalID = goal.id
        withAnimation {
            modelContext.delete(goal)
            try? modelContext.save()
        }
        ReminderManager.cancelReminder(for: goalID)
    }
}
#endif
