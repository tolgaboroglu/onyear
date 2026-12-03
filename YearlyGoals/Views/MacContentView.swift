#if os(macOS)
import SwiftData
import SwiftUI

struct MacContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: [SortDescriptor(\YearlyGoal.sortOrder), SortDescriptor(\YearlyGoal.createdAt)])
    private var allGoals: [YearlyGoal]

    @AppStorage("selectedYear") private var storedYear: Int = 0
    @AppStorage("savedCustomYears") private var savedYearsRaw: String = ""
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false
    @AppStorage("appLanguage") private var appLanguageRaw: String = AppLanguage.system.rawValue

    @Binding var showNewGoalSheet: Bool
    @Binding var showSettings: Bool

    @State private var statusFilter: GoalStatusFilter = .all
    @State private var selectedCategory: GoalCategory? = nil
    @State private var editingGoal: YearlyGoal? = nil
    @State private var showAddYearPopover = false
    @State private var newCustomYear: Int = YearHelpers.defaultYear() + 3

    private var activeYear: Int {
        storedYear > 0 ? storedYear : YearHelpers.defaultYear()
    }

    private var sidebarSelection: Binding<Int?> {
        Binding(
            get: { activeYear },
            set: { newValue in
                if let newValue {
                    storedYear = newValue
                    selectedCategory = nil
                }
            }
        )
    }

    private var defaultYears: Set<Int> {
        let base = YearHelpers.defaultYear()
        return Set([base - 1, base, base + 1, base + 2])
    }

    private var savedCustomYears: Set<Int> {
        SavedYearsStore.parse(savedYearsRaw)
    }

    private var yearsToShow: [Int] {
        var set = defaultYears
        set.insert(activeYear)
        set.formUnion(savedCustomYears)
        for goal in allGoals {
            set.insert(goal.year)
        }
        return set.sorted()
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

        NavigationSplitView {
            sidebarContent
                .navigationSplitViewColumnWidth(min: 220, ideal: 250, max: 300)
        } detail: {
            detailContent
        }
        .navigationTitle("")
        .toolbar {
            ToolbarItem(placement: .principal) {
                OnyearLogoView(progress: overallYearProgress, fontSize: 19)
            }

            ToolbarItemGroup(placement: .primaryAction) {
                Button {
                    showSettings = true
                } label: {
                    Label(L10n.string("settings.title"), systemImage: "gearshape")
                }
                .help(L10n.string("settings.title"))

                Button {
                    showNewGoalSheet = true
                } label: {
                    Label(L10n.string("editor.new_title"), systemImage: "plus")
                }
                .help("\(L10n.string("editor.new_title")) (⌘N)")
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
            .frame(minWidth: 460, minHeight: 540)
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
            .frame(minWidth: 460, minHeight: 560)
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheet(
                allGoals: allGoals,
                onReplayOnboarding: {
                    hasCompletedOnboarding = false
                }
            )
            .frame(minWidth: 460, minHeight: 500)
        }
    }

    // MARK: - Sidebar
    private var sidebarContent: some View {
        VStack(spacing: 0) {
            List(selection: sidebarSelection) {
                Section(L10n.string("year_picker.your_years")) {
                    ForEach(yearsToShow, id: \.self) { year in
                        let yearGoals = allGoals.filter { $0.year == year }
                        let completed = yearGoals.filter(\.effectiveIsCompleted).count
                        let progress: Double = yearGoals.isEmpty
                            ? 0
                            : yearGoals.reduce(0.0) { $0 + $1.progress } / Double(yearGoals.count)
                        let canDelete = yearGoals.isEmpty && !defaultYears.contains(year) && year != activeYear

                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(String(year))
                                        .font(.headline.weight(.bold))
                                        .monospacedDigit()

                                    if year == YearHelpers.defaultYear() {
                                        Text(L10n.string("year_picker.featured_badge"))
                                            .font(.caption2.weight(.semibold))
                                            .foregroundStyle(AppPalette.accent)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(AppPalette.accent.opacity(0.15), in: Capsule())
                                    }
                                }

                                Text(
                                    yearGoals.isEmpty
                                        ? L10n.string("year_picker.no_goals_yet")
                                        : "\(completed)/\(yearGoals.count)"
                                )
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }

                            Spacer()

                            if !yearGoals.isEmpty {
                                Text("\(Int((progress * 100).rounded()))%")
                                    .font(.caption.weight(.semibold))
                                    .monospacedDigit()
                                    .foregroundStyle(progress >= 1.0 ? AppPalette.success : .secondary)
                            }
                        }
                        .padding(.vertical, 4)
                        .tag(year)
                        .contextMenu {
                            if canDelete {
                                Button(role: .destructive) {
                                    removeSavedYearIfAllowed(year)
                                } label: {
                                    Label(L10n.string("action.delete"), systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.sidebar)

            Divider()

            HStack {
                Button {
                    newCustomYear = min(2100, (yearsToShow.max() ?? YearHelpers.defaultYear()) + 1)
                    showAddYearPopover = true
                } label: {
                    Label(L10n.string("year_picker.custom_section"), systemImage: "plus.circle")
                        .font(.subheadline.weight(.medium))
                }
                .buttonStyle(.borderless)
                .popover(isPresented: $showAddYearPopover, arrowEdge: .top) {
                    addYearPopover
                }

                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
    }

    private var addYearPopover: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(L10n.string("year_picker.choose_any"))
                .font(.headline)

            HStack(spacing: 12) {
                Picker("", selection: $newCustomYear) {
                    ForEach(2000...2100, id: \.self) { year in
                        Text(String(year)).monospacedDigit().tag(year)
                    }
                }
                .labelsHidden()
                .frame(width: 100)

                Stepper("", value: $newCustomYear, in: 2000...2100)
                    .labelsHidden()
            }

            HStack {
                Spacer()
                Button(L10n.format("year_picker.open_year", String(newCustomYear))) {
                    addSavedYear(newCustomYear)
                    storedYear = newCustomYear
                    selectedCategory = nil
                    showAddYearPopover = false
                }
                .buttonStyle(.borderedProminent)
                .tint(AppPalette.accent)
            }
        }
        .padding(16)
        .frame(width: 240)
    }

    // MARK: - Detail Content
    private var detailContent: some View {
        List {
            YearProgressCard(
                year: activeYear,
                goals: goalsForYear,
                onTapYear: { showAddYearPopover = true }
            )
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
            .listRowInsets(EdgeInsets(top: 20, leading: 28, bottom: 10, trailing: 28))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)

            if goalsForYear.isEmpty {
                EmptyYearView(
                    year: activeYear,
                    onAddCustom: { showNewGoalSheet = true },
                    onSelectTemplate: addFromTemplate
                )
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
                .listRowInsets(EdgeInsets(top: 8, leading: 28, bottom: 24, trailing: 28))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            } else {
                filterControls
                    .frame(maxWidth: 720, alignment: .leading)
                    .frame(maxWidth: .infinity)
                    .listRowInsets(EdgeInsets(top: 6, leading: 28, bottom: 8, trailing: 28))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)

                if filteredGoals.isEmpty {
                    VStack(spacing: 10) {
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
                        .buttonStyle(.bordered)
                    }
                    .frame(maxWidth: 720)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 36)
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                } else {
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
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(AppPalette.cardBackground)
                                .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
                        )
                        .frame(maxWidth: 720)
                        .frame(maxWidth: .infinity)
                        .listRowInsets(EdgeInsets(top: 5, leading: 28, bottom: 5, trailing: 28))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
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
                        .contextMenu {
                            Button {
                                withAnimation {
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

                            Button {
                                editingGoal = goal
                            } label: {
                                Label(L10n.string("editor.edit_title"), systemImage: "pencil")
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

                            Divider()

                            Button(role: .destructive) {
                                deleteGoal(goal)
                            } label: {
                                Label(L10n.string("action.delete"), systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(AppPalette.groupedBackground)
    }

    private var filterControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker(L10n.string("filter.status"), selection: $statusFilter) {
                ForEach(GoalStatusFilter.allCases) { filter in
                    Text(filter.localizedTitle).tag(filter)
                }
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 360)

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
                    .fill(isSelected ? tint : AppPalette.cardBackground)
            )
        }
        .buttonStyle(.plain)
    }

    private func addSavedYear(_ year: Int) {
        var updated = savedCustomYears
        updated.insert(year)
        savedYearsRaw = SavedYearsStore.encode(updated)
    }

    private func removeSavedYearIfAllowed(_ year: Int) {
        let hasGoals = allGoals.contains { $0.year == year }
        guard !hasGoals, !defaultYears.contains(year), year != activeYear else { return }
        var updated = savedCustomYears
        updated.remove(year)
        savedYearsRaw = SavedYearsStore.encode(updated)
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
