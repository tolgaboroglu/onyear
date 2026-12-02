import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case tr
    case en

    var id: String { rawValue }

    static var current: AppLanguage {
        let raw = UserDefaults.standard.string(forKey: "appLanguage") ?? AppLanguage.system.rawValue
        return AppLanguage(rawValue: raw) ?? .system
    }

    var localizedTitle: String {
        switch self {
        case .system: return L10n.string("language.system")
        case .tr: return "Türkçe"
        case .en: return "English"
        }
    }

    var locale: Locale {
        switch self {
        case .system: return .autoupdatingCurrent
        case .tr: return Locale(identifier: "tr")
        case .en: return Locale(identifier: "en")
        }
    }

    var resourceCode: String? {
        switch self {
        case .system: return nil
        case .tr: return "tr"
        case .en: return "en"
        }
    }
}

enum L10n {
    static func string(_ key: String, language: AppLanguage? = nil) -> String {
        let activeLanguage = language ?? AppLanguage.current
        let bundle = resolvedBundle(for: activeLanguage)
        return bundle.localizedString(forKey: key, value: nil, table: nil)
    }

    static func format(_ key: String, _ arguments: CVarArg..., language: AppLanguage? = nil) -> String {
        let activeLanguage = language ?? AppLanguage.current
        let formatString = string(key, language: activeLanguage)
        return String(format: formatString, locale: activeLanguage.locale, arguments: arguments)
    }

    private static func resolvedBundle(for language: AppLanguage) -> Bundle {
        if let code = language.resourceCode,
           let path = Bundle.main.path(forResource: code, ofType: "lproj"),
           let bundle = Bundle(path: path) {
            return bundle
        }
        return .main
    }
}
