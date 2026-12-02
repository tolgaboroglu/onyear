import SwiftData
import SwiftUI

@main
struct YearlyGoalsApp: App {
    @AppStorage("appTheme") private var appThemeRaw: String = AppTheme.system.rawValue
    @AppStorage("appLanguage") private var appLanguageRaw: String = AppLanguage.system.rawValue
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding: Bool = false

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
                    ContentView()
                } else {
                    OnboardingView {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                            hasCompletedOnboarding = true
                        }
                    }
                }
            }
            .environment(\.locale, activeLanguage.locale)
            .onAppear {
                activeTheme.applyToAllWindows()
                ReminderManager.configureDelegate()
            }
            .onChange(of: appThemeRaw) { _, newValue in
                (AppTheme(rawValue: newValue) ?? .system).applyToAllWindows()
            }
        }
        .modelContainer(for: YearlyGoal.self)
    }
}
