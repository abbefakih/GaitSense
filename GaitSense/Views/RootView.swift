import SwiftUI

struct RootView: View {
    @ObservedObject private var themeStore = GaitThemeStore.shared
    @AppStorage(GaitTheme.darkModeKey) private var darkMode = false
    @AppStorage(GaitTheme.paletteKey) private var paletteRaw = GaitPalette.mint.rawValue

    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Overview", systemImage: "waveform.path.ecg") }
            LiveSessionView()
                .tabItem { Label("Record", systemImage: "figure.walk") }
            RouteExplorerView()
                .tabItem { Label("Map", systemImage: "map.fill") }
            AnalyticsLabView()
                .tabItem { Label("Insights", systemImage: "chart.xyaxis.line") }
            MoreHubView()
                .tabItem { Label("More", systemImage: "ellipsis.circle") }
        }
        .tint(GaitTheme.mint)
        .background(GaitTheme.background)
        .preferredColorScheme(themeStore.isDark ? .dark : .light)
        .onAppear { GaitThemeStore.shared.apply(palette: paletteRaw, darkMode: darkMode) }
        .onChange(of: darkMode) { _, value in GaitThemeStore.shared.apply(darkMode: value) }
        .onChange(of: paletteRaw) { _, value in GaitThemeStore.shared.apply(palette: value) }
        .environmentObject(themeStore)
    }
}
