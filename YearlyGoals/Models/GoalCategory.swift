import SwiftUI

enum GoalCategory: String, CaseIterable, Codable, Identifiable {
    case personal
    case health
    case career
    case learning
    case finance
    case travel
    case creative

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .personal: return L10n.string("category.personal")
        case .health: return L10n.string("category.health")
        case .career: return L10n.string("category.career")
        case .learning: return L10n.string("category.learning")
        case .finance: return L10n.string("category.finance")
        case .travel: return L10n.string("category.travel")
        case .creative: return L10n.string("category.creative")
        }
    }

    var systemImage: String {
        switch self {
        case .personal: return "sparkles"
        case .health: return "heart.fill"
        case .career: return "briefcase.fill"
        case .learning: return "book.fill"
        case .finance: return "banknote.fill"
        case .travel: return "airplane"
        case .creative: return "paintbrush.fill"
        }
    }

    var tintColor: Color {
        switch self {
        case .personal: return Color(red: 0.36, green: 0.44, blue: 0.90)
        case .health: return Color(red: 0.13, green: 0.67, blue: 0.49)
        case .career: return Color(red: 0.19, green: 0.35, blue: 0.85)
        case .learning: return Color(red: 0.56, green: 0.34, blue: 0.86)
        case .finance: return Color(red: 0.85, green: 0.56, blue: 0.08)
        case .travel: return Color(red: 0.09, green: 0.57, blue: 0.78)
        case .creative: return Color(red: 0.88, green: 0.33, blue: 0.38)
        }
    }
}
