import SwiftUI

/// `UserDefaults` keys for the settings stored with `@AppStorage`.
enum SettingsKey {
    static let appearance = "settings.appearance"
    static let language = "settings.language"
    static let selectedTab = "ui.selectedTab"
}

/// The tabs of the app. The selected one is remembered between launches.
enum AppTab: String {
    case tasks
    case overview
    case settings
}

enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    /// `nil` follows the device setting.
    var colorScheme: ColorScheme? {
        switch self {
        case .system:
            return nil
        case .light:
            return .light
        case .dark:
            return .dark
        }
    }

    var titleKey: LocalizedStringKey {
        switch self {
        case .system:
            return "settings.appearance.system"
        case .light:
            return "settings.appearance.light"
        case .dark:
            return "settings.appearance.dark"
        }
    }
}

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case arabic = "ar"
    case english = "en"

    var id: String { rawValue }

    /// `nil` follows the device language.
    var locale: Locale? {
        switch self {
        case .system:
            return nil
        case .arabic, .english:
            return Locale(identifier: rawValue)
        }
    }

    /// `nil` follows the device language.
    var layoutDirection: LayoutDirection? {
        switch self {
        case .system:
            return nil
        case .arabic:
            return .rightToLeft
        case .english:
            return .leftToRight
        }
    }

    /// Each language is named in its own script so it is readable whatever
    /// language the app is currently showing.
    var title: Text {
        switch self {
        case .system:
            return Text(loc: "settings.language.system")
        case .arabic:
            return Text(verbatim: "العربية")
        case .english:
            return Text(verbatim: "English")
        }
    }
}

/// Shows the wrapped views in the chosen language and layout direction.
///
/// The override reaches everything SwiftUI draws. Text supplied by iOS itself,
/// such as the search field's Cancel button, keeps the device language.
struct LanguageOverride: ViewModifier {
    let language: AppLanguage

    @Environment(\.locale) private var deviceLocale
    @Environment(\.layoutDirection) private var deviceLayoutDirection

    func body(content: Content) -> some View {
        content
            .environment(\.locale, language.locale ?? deviceLocale)
            .environment(\.layoutDirection, language.layoutDirection ?? deviceLayoutDirection)
    }
}
