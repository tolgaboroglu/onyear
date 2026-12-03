import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    @AppStorage("appTheme") private var appThemeRaw: String = AppTheme.system.rawValue
    @AppStorage("appLanguage") private var appLanguageRaw: String = AppLanguage.system.rawValue
    let allGoals: [YearlyGoal]
    let onReplayOnboarding: () -> Void

    @State private var isExporting = false
    @State private var isImporting = false
    @State private var exportDocument: GoalBackupDocument?
    @State private var alertMessage: String?

    private var selectedTheme: Binding<AppTheme> {
        Binding(
            get: { AppTheme(rawValue: appThemeRaw) ?? .system },
            set: { newTheme in
                appThemeRaw = newTheme.rawValue
                newTheme.applyToAllWindows()
            }
        )
    }

    private var selectedLanguage: Binding<AppLanguage> {
        Binding(
            get: { AppLanguage(rawValue: appLanguageRaw) ?? .system },
            set: { newLanguage in
                appLanguageRaw = newLanguage.rawValue
            }
        )
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(L10n.string("settings.appearance")) {
                    Picker(L10n.string("settings.theme"), selection: selectedTheme) {
                        ForEach(AppTheme.allCases) { theme in
                            Text(theme.localizedTitle).tag(theme)
                        }
                    }
                    .pickerStyle(.segmented)

                    Picker(L10n.string("settings.language"), selection: selectedLanguage) {
                        ForEach(AppLanguage.allCases) { lang in
                            Text(lang.localizedTitle).tag(lang)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section(L10n.string("settings.storage")) {
                    HStack(alignment: .top, spacing: 12) {
                        #if os(macOS)
                        Image(systemName: "laptopcomputer")
                            .font(.title2)
                            .foregroundStyle(AppPalette.accent)
                            .frame(width: 28)
                        #else
                        Image(systemName: "iphone.gen3")
                            .font(.title2)
                            .foregroundStyle(AppPalette.accent)
                            .frame(width: 28)
                        #endif

                        VStack(alignment: .leading, spacing: 4) {
                            Text(L10n.string("settings.local_only_title"))
                                .font(.subheadline.weight(.semibold))
                            #if os(macOS)
                            Text(L10n.string("settings.mac.local_only_body"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            #else
                            Text(L10n.string("settings.local_only_body"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            #endif
                        }
                    }
                    .padding(.vertical, 4)

                    Button {
                        exportDocument = GoalBackupDocument(goals: allGoals)
                        isExporting = true
                    } label: {
                        Label(L10n.string("settings.export_backup"), systemImage: "square.and.arrow.up")
                    }
                    .disabled(allGoals.isEmpty)

                    Button {
                        isImporting = true
                    } label: {
                        Label(L10n.string("settings.import_backup"), systemImage: "square.and.arrow.down")
                    }
                }

                Section(L10n.string("settings.about")) {
                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                            onReplayOnboarding()
                        }
                    } label: {
                        Label(L10n.string("settings.replay_intro"), systemImage: "sparkles")
                    }

                    HStack {
                        Text(L10n.string("settings.total_goals"))
                        Spacer()
                        Text("\(allGoals.count)")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    HStack {
                        Text(L10n.string("settings.version"))
                        Spacer()
                        Text("1.0")
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle(L10n.string("settings.title"))
            .inlineNavigationBarTitle()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.string("action.done")) {
                        dismiss()
                    }
                }
            }
            .fileExporter(
                isPresented: $isExporting,
                document: exportDocument ?? GoalBackupDocument(goals: allGoals),
                contentType: .json,
                defaultFilename: "onyear-backup"
            ) { result in
                if case .failure(let error) = result {
                    alertMessage = error.localizedDescription
                }
            }
            .fileImporter(
                isPresented: $isImporting,
                allowedContentTypes: [.json]
            ) { result in
                handleImport(result)
            }
            .alert(
                L10n.string("settings.backup_status"),
                isPresented: Binding(
                    get: { alertMessage != nil },
                    set: { if !$0 { alertMessage = nil } }
                )
            ) {
                Button(L10n.string("action.ok"), role: .cancel) {}
            } message: {
                Text(alertMessage ?? "")
            }
        }
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .failure(let error):
            alertMessage = error.localizedDescription
        case .success(let url):
            let didStart = url.startAccessingSecurityScopedResource()
            defer {
                if didStart {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            do {
                let data = try Data(contentsOf: url)
                let items = try GoalBackupDocument.decode(from: data)
                let existingIDs = Set(allGoals.map(\.id))
                var importedCount = 0

                for item in items where !existingIDs.contains(item.id) {
                    let model = item.toModel()
                    modelContext.insert(model)
                    ReminderManager.syncReminder(for: model)
                    importedCount += 1
                }

                try modelContext.save()
                alertMessage = L10n.format("settings.import_success", importedCount)
            } catch {
                alertMessage = L10n.string("settings.import_error")
            }
        }
    }
}
