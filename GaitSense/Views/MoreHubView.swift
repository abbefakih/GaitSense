import SwiftUI

struct MoreHubView: View {
    @ObservedObject private var themeStore = GaitThemeStore.shared
    var body: some View {
        NavigationStack {
            List {
                Section("Your activity") {
                    NavigationLink {
                        HistoryView()
                    } label: {
                        Label("Walking history", systemImage: "clock.arrow.circlepath")
                    }
                    NavigationLink {
                        HealthView()
                    } label: {
                        Label("Apple Health", systemImage: "heart.text.square")
                    }
                }
                Section("Personalise") {
                    NavigationLink {
                        SettingsView()
                    } label: {
                        Label("Settings & appearance", systemImage: "slider.horizontal.3")
                    }
                }
                Section {
                    VStack(alignment: .leading, spacing: 7) {
                        Label("GaitSense", systemImage: "figure.walk.motion")
                            .font(.headline).foregroundStyle(GaitTheme.mint)
                        Text("Movement, measured.")
                            .font(.subheadline).foregroundStyle(GaitTheme.primaryText)
                        Text("A research prototype for exploring walking patterns. It is not a medical diagnostic tool.")
                            .font(.caption).foregroundStyle(GaitTheme.muted)
                    }
                    .padding(.vertical, 8)
                    .listRowBackground(Color.clear)
                }
            }
            .scrollContentBackground(.hidden)
            .background(GaitTheme.background)
            .navigationTitle("More")
        }
    }
}
