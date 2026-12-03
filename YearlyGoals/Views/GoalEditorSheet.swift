import SwiftUI
import UserNotifications

struct GoalEditorDraft {
    let title: String
    let notes: String
    let year: Int
    let category: GoalCategory
    let kind: GoalKind
    let currentValue: Int
    let targetValue: Int
    let unit: String
    let reminderRepeat: GoalReminderRepeat
    let reminderDate: Date?
    let reminderIntervalHours: Int
}

struct GoalEditorSheet: View {
    @Environment(\.dismiss) private var dismiss

    let editingGoal: YearlyGoal?
    let initialYear: Int
    let onSave: (GoalEditorDraft) -> Void
    let onDelete: (() -> Void)?

    @State private var title: String
    @State private var notes: String
    @State private var year: Int
    @State private var category: GoalCategory
    @State private var kind: GoalKind
    @State private var targetValue: Int
    @State private var currentValue: Int
    @State private var unit: String

    @State private var reminderEnabled: Bool
    @State private var reminderRepeat: GoalReminderRepeat
    @State private var reminderDate: Date
    @State private var reminderIntervalHours: Int
    @State private var reminderWeekday: Int
    @State private var reminderMonthDay: Int
    @State private var notificationDenied = false

    @State private var showDeleteConfirm = false
    @FocusState private var titleFocused: Bool

    init(
        editingGoal: YearlyGoal? = nil,
        initialYear: Int,
        onSave: @escaping (GoalEditorDraft) -> Void,
        onDelete: (() -> Void)? = nil
    ) {
        self.editingGoal = editingGoal
        self.initialYear = initialYear
        self.onSave = onSave
        self.onDelete = onDelete

        let calendar = Calendar.current
        let defaultReminderDate = editingGoal?.reminderDate
            ?? calendar.date(bySettingHour: 20, minute: 0, second: 0, of: Date().addingTimeInterval(3600))
            ?? Date().addingTimeInterval(3600)

        let existingRepeat = editingGoal?.reminderRepeat ?? .none

        _title = State(initialValue: editingGoal?.title ?? "")
        _notes = State(initialValue: editingGoal?.notes ?? "")
        _year = State(initialValue: editingGoal?.year ?? initialYear)
        _category = State(initialValue: editingGoal?.category ?? .personal)
        _kind = State(initialValue: editingGoal?.kind ?? .checklist)
        _targetValue = State(initialValue: editingGoal?.targetValue ?? 12)
        _currentValue = State(initialValue: editingGoal?.currentValue ?? 0)
        _unit = State(initialValue: editingGoal?.unit ?? "")

        _reminderEnabled = State(initialValue: existingRepeat != .none)
        _reminderRepeat = State(initialValue: existingRepeat == .none ? .daily : existingRepeat)
        _reminderDate = State(initialValue: defaultReminderDate)
        _reminderIntervalHours = State(initialValue: max(1, min(12, editingGoal?.reminderIntervalHours ?? 2)))
        _reminderWeekday = State(initialValue: calendar.component(.weekday, from: defaultReminderDate))
        _reminderMonthDay = State(initialValue: calendar.component(.day, from: defaultReminderDate))
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var weekdayChoices: [(id: Int, label: String)] {
        var calendar = Calendar.current
        calendar.locale = AppLanguage.current.locale
        let symbols = calendar.weekdaySymbols
        // Order Monday..Sunday (2,3,4,5,6,7,1)
        let order = [2, 3, 4, 5, 6, 7, 1]
        return order.map { day in
            (day, symbols[day - 1].capitalized(with: calendar.locale))
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(
                        "",
                        text: $title,
                        prompt: Text(L10n.string("editor.title_placeholder"))
                    )
                    .labelsHidden()
                    .focused($titleFocused)
                    .submitLabel(.done)

                    TextField(
                        "",
                        text: $notes,
                        prompt: Text(L10n.string("editor.notes_placeholder")),
                        axis: .vertical
                    )
                    .labelsHidden()
                    .lineLimit(2...5)
                }

                Section(L10n.string("editor.section.tracking")) {
                    Picker(L10n.string("editor.goal_type"), selection: $kind) {
                        ForEach(GoalKind.allCases) { item in
                            Text(item.localizedTitle).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)

                    if kind == .measurable {
                        Stepper(value: $targetValue, in: 1...10000) {
                            HStack {
                                Text(L10n.string("editor.target"))
                                Spacer()
                                Text("\(targetValue)")
                                    .fontWeight(.semibold)
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .onChange(of: targetValue) { _, newValue in
                            if currentValue > newValue {
                                currentValue = newValue
                            }
                        }

                        if editingGoal != nil {
                            Stepper(value: $currentValue, in: 0...max(1, targetValue)) {
                                HStack {
                                    Text(L10n.string("editor.current_progress"))
                                    Spacer()
                                    Text("\(currentValue)")
                                        .fontWeight(.semibold)
                                        .monospacedDigit()
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }

                        TextField(
                            "",
                            text: $unit,
                            prompt: Text(L10n.string("editor.unit_placeholder"))
                        )
                        .labelsHidden()
                    }
                }

                Section(L10n.string("editor.section.reminder")) {
                    Toggle(isOn: $reminderEnabled.animation(.spring(response: 0.35, dampingFraction: 0.85))) {
                        Label(L10n.string("reminder.enable"), systemImage: "bell.badge")
                    }
                    .tint(AppPalette.accent)
                    .onChange(of: reminderEnabled) { _, isOn in
                        guard isOn else {
                            notificationDenied = false
                            return
                        }
                        Task {
                            let granted = await ReminderManager.requestAuthorizationIfNeeded()
                            await MainActor.run {
                                notificationDenied = !granted
                            }
                        }
                    }

                    if reminderEnabled {
                        Picker(L10n.string("reminder.frequency"), selection: $reminderRepeat) {
                            ForEach(GoalReminderRepeat.activeCases) { option in
                                Text(option.localizedTitle).tag(option)
                            }
                        }

                        reminderDetailControls

                        if notificationDenied {
                            VStack(alignment: .leading, spacing: 8) {
                                Text(L10n.string("reminder.permission_denied"))
                                    .font(.caption)
                                    .foregroundStyle(.orange)

                                Button(L10n.string("reminder.open_settings")) {
                                    PlatformActions.openNotificationSettings()
                                }
                                .font(.caption.weight(.semibold))
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                Section(L10n.string("editor.section.category")) {
                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 105), spacing: 8)],
                        spacing: 8
                    ) {
                        ForEach(GoalCategory.allCases) { item in
                            let isSelected = category == item
                            Button {
                                category = item
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: item.systemImage)
                                        .font(.caption)
                                    Text(item.localizedTitle)
                                        .font(.caption.weight(.semibold))
                                        .lineLimit(1)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .padding(.horizontal, 8)
                                .foregroundStyle(isSelected ? .white : item.tintColor)
                                .background(
                                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                                        .fill(isSelected ? item.tintColor : item.tintColor.opacity(0.12))
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section(L10n.string("editor.section.year")) {
                    Stepper(value: $year, in: 2000...2100) {
                        HStack {
                            Text(L10n.string("editor.year_label"))
                            Spacer()
                            Text(String(year))
                                .fontWeight(.bold)
                                .monospacedDigit()
                                .foregroundStyle(AppPalette.accent)
                        }
                    }
                }

                if editingGoal != nil, onDelete != nil {
                    Section {
                        Button(role: .destructive) {
                            showDeleteConfirm = true
                        } label: {
                            HStack {
                                Spacer()
                                Label(L10n.string("action.delete_goal"), systemImage: "trash")
                                Spacer()
                            }
                        }
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(
                editingGoal == nil
                    ? L10n.string("editor.new_title")
                    : L10n.string("editor.edit_title")
            )
            .inlineNavigationBarTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L10n.string("action.cancel")) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.string("action.save")) {
                        let cleanedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
                        let cleanedNotes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
                        let cleanedUnit = unit.trimmingCharacters(in: .whitespacesAndNewlines)

                        let resolvedRepeat: GoalReminderRepeat = reminderEnabled ? reminderRepeat : .none
                        let resolvedDate: Date? = reminderEnabled ? computedReminderDate() : nil

                        let draft = GoalEditorDraft(
                            title: cleanedTitle,
                            notes: cleanedNotes,
                            year: year,
                            category: category,
                            kind: kind,
                            currentValue: min(currentValue, max(1, targetValue)),
                            targetValue: max(1, targetValue),
                            unit: cleanedUnit,
                            reminderRepeat: resolvedRepeat,
                            reminderDate: resolvedDate,
                            reminderIntervalHours: reminderIntervalHours
                        )
                        onSave(draft)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(!canSave)
                }
            }
            .onAppear {
                if editingGoal == nil {
                    titleFocused = true
                }
                if reminderEnabled {
                    Task {
                        let status = await ReminderManager.authorizationStatus()
                        await MainActor.run {
                            notificationDenied = (status == .denied)
                        }
                    }
                }
            }
            .confirmationDialog(
                L10n.string("delete.confirm_title"),
                isPresented: $showDeleteConfirm,
                titleVisibility: .visible
            ) {
                Button(L10n.string("action.delete"), role: .destructive) {
                    onDelete?()
                    dismiss()
                }
                Button(L10n.string("action.cancel"), role: .cancel) {}
            }
        }
    }

    @ViewBuilder
    private var reminderDetailControls: some View {
        switch reminderRepeat {
        case .none:
            EmptyView()
        case .once:
            DatePicker(
                L10n.string("reminder.date_time"),
                selection: $reminderDate,
                in: Date()...,
                displayedComponents: [.date, .hourAndMinute]
            )
        case .hourly:
            Stepper(value: $reminderIntervalHours, in: 1...12) {
                HStack {
                    Text(L10n.string("reminder.every_hours_label"))
                    Spacer()
                    Text(
                        reminderIntervalHours == 1
                            ? L10n.string("reminder.badge.every_hour")
                            : L10n.format("reminder.badge.every_n_hours", reminderIntervalHours)
                    )
                    .fontWeight(.semibold)
                    .foregroundStyle(.secondary)
                }
            }
        case .daily:
            DatePicker(
                L10n.string("reminder.time"),
                selection: $reminderDate,
                displayedComponents: .hourAndMinute
            )
        case .weekly:
            Picker(L10n.string("reminder.weekday"), selection: $reminderWeekday) {
                ForEach(weekdayChoices, id: \.id) { choice in
                    Text(choice.label).tag(choice.id)
                }
            }
            DatePicker(
                L10n.string("reminder.time"),
                selection: $reminderDate,
                displayedComponents: .hourAndMinute
            )
        case .monthly:
            Stepper(value: $reminderMonthDay, in: 1...31) {
                HStack {
                    Text(L10n.string("reminder.day_of_month"))
                    Spacer()
                    Text("\(reminderMonthDay)")
                        .fontWeight(.semibold)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
            DatePicker(
                L10n.string("reminder.time"),
                selection: $reminderDate,
                displayedComponents: .hourAndMinute
            )
        }
    }

    private func computedReminderDate() -> Date {
        let calendar = Calendar.current
        let timeComps = calendar.dateComponents([.hour, .minute], from: reminderDate)

        switch reminderRepeat {
        case .once, .daily, .hourly, .none:
            return reminderDate
        case .weekly:
            var comps = DateComponents()
            comps.weekday = reminderWeekday
            comps.hour = timeComps.hour
            comps.minute = timeComps.minute
            return calendar.nextDate(after: Date(), matching: comps, matchingPolicy: .nextTime) ?? reminderDate
        case .monthly:
            var comps = DateComponents()
            comps.day = reminderMonthDay
            comps.hour = timeComps.hour
            comps.minute = timeComps.minute
            return calendar.nextDate(after: Date(), matching: comps, matchingPolicy: .nextTimePreservingSmallerComponents) ?? reminderDate
        }
    }
}
