import SwiftUI
import Combine

enum GaitPalette: String, CaseIterable, Identifiable {
    case mint = "Nordic Mint"
    case ocean = "Ocean Blue"
    case turquoise = "Soft Turquoise"
    case forest = "Forest Green"
    case sand = "Warm Sand"
    case sunset = "Sunset Orange"

    var id: String { rawValue }
    var accent: Color {
        switch self {
        case .mint: return Color(red: 0.30, green: 0.88, blue: 0.72)
        case .ocean: return Color(red: 0.28, green: 0.57, blue: 0.82)
        case .turquoise: return Color(red: 0.36, green: 0.72, blue: 0.70)
        case .forest: return Color(red: 0.43, green: 0.66, blue: 0.48)
        case .sand: return Color(red: 0.84, green: 0.68, blue: 0.42)
        case .sunset: return Color(red: 0.86, green: 0.48, blue: 0.34)
        }
    }
}

final class GaitThemeStore: ObservableObject {
    static let shared = GaitThemeStore()

    @Published private(set) var paletteRaw: String
    @Published private(set) var isDark: Bool

    private init() {
        paletteRaw = UserDefaults.standard.string(forKey: GaitTheme.paletteKey) ?? GaitPalette.mint.rawValue
        isDark = UserDefaults.standard.object(forKey: GaitTheme.darkModeKey) as? Bool ?? false
    }

    /// Call on the main thread whenever the persisted appearance settings change.
    func apply(palette: String? = nil, darkMode: Bool? = nil) {
        if let palette {
            UserDefaults.standard.set(palette, forKey: GaitTheme.paletteKey)
            if paletteRaw != palette { paletteRaw = palette }
        }
        if let darkMode {
            UserDefaults.standard.set(darkMode, forKey: GaitTheme.darkModeKey)
            if isDark != darkMode { isDark = darkMode }
        }
    }
}

enum GaitTheme {
    static let paletteKey = "gaitsense.palette"
    static let darkModeKey = "gaitsense.darkMode"
    static var palette: GaitPalette {
        GaitPalette(rawValue: GaitThemeStore.shared.paletteRaw) ?? .mint
    }
    static var isDark: Bool { GaitThemeStore.shared.isDark }
    static var mint: Color { palette.accent }
    static var cyan: Color { Color(red: 0.30, green: 0.66, blue: 0.88) }
    static var amber: Color { Color(red: 0.91, green: 0.66, blue: 0.34) }
    static var background: Color {
        isDark ? Color(red: 0.035, green: 0.055, blue: 0.085) : Color(red: 0.95, green: 0.965, blue: 0.975)
    }
    static var surface: Color {
        isDark ? Color(red: 0.075, green: 0.105, blue: 0.14) : .white
    }
    static var elevated: Color {
        isDark ? Color(red: 0.11, green: 0.15, blue: 0.19) : Color(red: 0.985, green: 0.99, blue: 0.995)
    }
    static var primaryText: Color { isDark ? .white : Color(red: 0.10, green: 0.14, blue: 0.18) }
    static var secondaryText: Color { isDark ? .white.opacity(0.72) : Color.black.opacity(0.68) }
    static var muted: Color { isDark ? .white.opacity(0.56) : Color.black.opacity(0.52) }
    static var border: Color { isDark ? .white.opacity(0.08) : .black.opacity(0.08) }
}

struct GlassCard<Content: View>: View {
    @ObservedObject private var themeStore = GaitThemeStore.shared
    @ViewBuilder var content: Content
    var body: some View {
        content.padding(16)
            .background(GaitTheme.surface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(GaitTheme.border, lineWidth: 1))
    }
}
