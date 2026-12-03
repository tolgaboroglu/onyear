import SwiftData
import SwiftUI

@main
struct YearlyGoalsApp: App {
    @AppStorage("appTheme") private var appThemeRaw: String = AppTheme.system.rawValue
    @AppStorage("appLanguage") private var appLanguageRaw: String = AppLanguage.system.rawValue
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false

    #if os(macOS)
    @State private var showNewGoalSheet = false
    @State private var showSettings = false
    #endif

    private var activeTheme: AppTheme {
        AppTheme(rawValue: appThemeRaw) ?? .system
    }

    private var activeLanguage: AppLanguage {
        AppLanguage(rawValue: appLanguageRaw) ?? .system
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if hasCompletedOnboarding {
                    #if os(macOS)
                    MacContentView(
                        showNewGoalSheet: $showNewGoalSheet,
                        showSettings: $showSettings
                    )
                    #else
                    ContentView()
                    #endif
                } else {
                    OnboardingView {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                            hasCompletedOnboarding = true
                        }
                    }
                }
            }
            .environment(\.locale, activeLanguage.locale)
            #if os(macOS)
            .frame(minWidth: 740, minHeight: 540)
            #endif
            .onAppear {
                activeTheme.applyToAllWindows()
                ReminderManager.configureDelegate()
            }
            .onChange(of: appThemeRaw) { _, newValue in
                (AppTheme(rawValue: newValue) ?? .system).applyToAllWindows()
            }
        }
        #if os(macOS)
        .defaultSize(width: 960, height: 700)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button(L10n.string("editor.new_title")) {
                    hasCompletedOnboarding = true
                    showNewGoalSheet = true
                }
                .keyboardShortcut("n", modifiers: .command)
            }
            CommandGroup(replacing: .appSettings) {
                Button(L10n.string("settings.title")) {
                    hasCompletedOnboarding = true
                    showSettings = true
                }
                .keyboardShortcut(",", modifiers: .command)
            }
        }
        #endif
        .modelContainer(for: YearlyGoal.self)
    }
}
