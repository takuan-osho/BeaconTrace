import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case english
    case japanese

    var id: Self { self }

    var locale: Locale {
        switch self {
        case .system:
            .autoupdatingCurrent
        case .english:
            Locale(identifier: "en")
        case .japanese:
            Locale(identifier: "ja")
        }
    }

    @MainActor
    var displayName: LocalizedStringResource {
        switch self {
        case .system:
            .appLanguageSystemDefault
        case .english:
            .appLanguageEnglish
        case .japanese:
            .appLanguageJapanese
        }
    }

    static func repaired(rawValue: String?) -> Self {
        rawValue.flatMap(Self.init(rawValue:)) ?? .system
    }
}
