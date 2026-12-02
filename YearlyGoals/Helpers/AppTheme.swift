import SwiftUI
import UIKit

enum AppTheme: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .system: return L10n.string("theme.system")
        case .light: return L10n.string("theme.light")
        case .dark: return L10n.string("theme.dark")
        }
    }

    var userInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return .unspecified
        case .light: return .light
        case .dark: return .dark
        }
    }

    @MainActor
    func applyToAllWindows() {
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.overrideUserInterfaceStyle = userInterfaceStyle
            }
        }
    }
}

enum AppPalette {
    static let accent = Color("AccentColor")
    static let heroGradientTop = Color(red: 0.18, green: 0.34, blue: 0.86)
    static let heroGradientBottom = Color(red: 0.10, green: 0.18, blue: 0.48)
    static let success = Color(red: 0.14, green: 0.72, blue: 0.50)
}
