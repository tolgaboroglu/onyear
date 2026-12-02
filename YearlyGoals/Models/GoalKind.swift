import Foundation

enum GoalKind: String, CaseIterable, Codable, Identifiable {
    case checklist
    case measurable

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .checklist: return L10n.string("kind.checklist")
        case .measurable: return L10n.string("kind.measurable")
        }
    }
}
