import SwiftUI
import UIKit

struct SettingsView: View {
    @ObservedObject private var themeStore = GaitThemeStore.shared
    @StateObject private var locationService = LocationService()
    @AppStorage(TrackingPreferences.modeKey) private var modeRawValue = TrackingMode.autoFinish.rawValue
    @AppStorage(TrackingPreferences.stationarySecondsKey) private var stationarySeconds = 30.0
    @AppStorage(TrackingPreferences.speedThresholdKey) private var speedThreshold = 0.5
    @AppStorage(GaitTheme.paletteKey) private var paletteRaw = GaitPalette.mint.rawValue
    @AppStorage(GaitTheme.darkModeKey) private var darkMode = false

    private var selectedMode: TrackingMode { TrackingMode(rawValue: modeRawValue) ?? .standard }
    private var selectedPalette: GaitPalette { GaitPalette(rawValue: paletteRaw) ?? .mint }

    private var locationPermissionTitle: String {
        switch locationService.authorizationStatus {
        case .authorizedAlways: return "Always allowed"
        case .authorizedWhenInUse: return "Allowed while using the app"
        case .denied: return "Location access denied"
        case .restricted: return "Location access restricted"
        case .notDetermined: return "Location permission not set"
        @unknown default: return "Location status unavailable"
        }
    }

    var body: some View {
        ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionHeading(title: "Appearance", subtitle: "Make GaitSense feel like your environment")
                            Toggle(isOn: $darkMode) {
                                Label(darkMode ? "Dark appearance" : "Light appearance",
                                      systemImage: darkMode ? "moon.stars.fill" : "sun.max.fill")
                                    .foregroundStyle(GaitTheme.primaryText)
                            }
                            .tint(GaitTheme.mint)
                            Divider().overlay(GaitTheme.border)
                            Text("Colour atmosphere").font(.subheadline.bold()).foregroundStyle(GaitTheme.primaryText)
                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 135), spacing: 9)], spacing: 9) {
                                ForEach(GaitPalette.allCases) { palette in
                                    Button {
                                        withAnimation(.easeInOut(duration: 0.22)) { paletteRaw = palette.rawValue }
                                    } label: {
                                        HStack(spacing: 9) {
                                            Circle().fill(palette.accent.gradient).frame(width: 23, height: 23)
                                            Text(palette.rawValue).font(.caption.bold()).lineLimit(1)
                                            Spacer(minLength: 0)
                                            if selectedPalette == palette {
                                                Image(systemName: "checkmark.circle.fill").foregroundStyle(palette.accent)
                                            }
                                        }
                                        .foregroundStyle(GaitTheme.primaryText)
                                        .padding(11)
                                        .background(GaitTheme.elevated, in: RoundedRectangle(cornerRadius: 13))
                                        .overlay(RoundedRectangle(cornerRadius: 13).stroke(selectedPalette == palette ? palette.accent : GaitTheme.border, lineWidth: selectedPalette == palette ? 2 : 1))
                                    }.buttonStyle(.plain)
                                }
                            }
                        }
                    }

                    GlassCard {
                        VStack(alignment: .leading, spacing: 10) {
                            SectionHeading(title: "Location & background recording",
                                           subtitle: "Route tracking is optional; steps and motion can be recorded without GPS.")
                            HStack(spacing: 10) {
                                Image(systemName: locationService.authorizationStatus == .authorizedAlways
                                      ? "location.fill" : "location")
                                    .foregroundStyle(GaitTheme.mint)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(locationPermissionTitle).font(.subheadline.bold())
                                        .foregroundStyle(GaitTheme.primaryText)
                                    Text("Always access is only needed if a route should continue when the app is in the background or the screen is locked.")
                                        .font(.caption).foregroundStyle(GaitTheme.muted)
                                }
                            }
                            if locationService.authorizationStatus == .authorizedWhenInUse {
                                Button {
                                    locationService.requestAlwaysPermission()
                                } label: {
                                    Label("Request Always access", systemImage: "location.circle")
                                        .font(.subheadline.bold())
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(GaitTheme.mint)
                            } else if locationService.authorizationStatus == .notDetermined {
                                Button {
                                    locationService.requestPermission()
                                } label: {
                                    Label("Allow location while using app", systemImage: "location")
                                        .font(.subheadline.bold())
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.bordered)
                                .tint(GaitTheme.mint)
                            } else if locationService.authorizationStatus == .denied ||
                                      locationService.authorizationStatus == .restricted {
                                Button {
                                    if let url = URL(string: UIApplication.openSettingsURLString) {
                                        UIApplication.shared.open(url)
                                    }
                                } label: {
                                    Label("Open iPhone Settings", systemImage: "gear")
                                        .font(.subheadline.bold())
                                        .frame(maxWidth: .infinity)
                                }
                                .buttonStyle(.bordered)
                                .tint(GaitTheme.mint)
                            } else {
                                Label("Background route access is enabled", systemImage: "checkmark.circle.fill")
                                    .font(.caption.bold()).foregroundStyle(GaitTheme.mint)
                            }
                        }
                    }

                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeading(title: "Recording behaviour", subtitle: "Choose how inactivity is handled")
                            ForEach(TrackingMode.allCases) { mode in
                                Button { modeRawValue = mode.rawValue } label: {
                                    HStack(spacing: 12) {
                                        Image(systemName: mode.symbol)
                                            .foregroundStyle(selectedMode == mode ? GaitTheme.background : GaitTheme.mint)
                                            .frame(width: 38, height: 38)
                                            .background(selectedMode == mode ? GaitTheme.mint : GaitTheme.mint.opacity(0.13), in: RoundedRectangle(cornerRadius: 11))
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(mode.title).font(.subheadline.bold()).foregroundStyle(GaitTheme.primaryText)
                                            Text(mode.subtitle).font(.caption).foregroundStyle(GaitTheme.muted).multilineTextAlignment(.leading)
                                        }
                                        Spacer()
                                        if selectedMode == mode { Image(systemName: "checkmark.circle.fill").foregroundStyle(GaitTheme.mint) }
                                    }
                                    .padding(11)
                                    .background(selectedMode == mode ? GaitTheme.mint.opacity(0.09) : GaitTheme.elevated, in: RoundedRectangle(cornerRadius: 14))
                                }.buttonStyle(.plain)
                            }
                        }
                    }

                    if selectedMode != .standard {
                        GlassCard {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionHeading(title: "Inactivity sensitivity", subtitle: "Applies to the next recording")
                                HStack { Text("Stationary interval").foregroundStyle(GaitTheme.primaryText); Spacer(); Text("\(Int(stationarySeconds)) sec").font(.headline.monospacedDigit()).foregroundStyle(GaitTheme.mint) }
                                Slider(value: $stationarySeconds, in: 10...60, step: 5).tint(GaitTheme.mint)
                                HStack { Text("10 sec"); Spacer(); Text("60 sec") }.font(.caption2).foregroundStyle(GaitTheme.muted)
                                HStack { Text("Movement threshold").foregroundStyle(GaitTheme.primaryText); Spacer(); Text(String(format: "%.2f m/s", speedThreshold)).foregroundStyle(GaitTheme.mint) }
                                Slider(value: $speedThreshold, in: 0.1...0.6, step: 0.05).tint(GaitTheme.mint)
                                Text("Automatic finish uses fresh, accurate GPS speed after movement has been detected. Your selected interval is used for the next recording. If GPS data becomes unavailable, the inactivity countdown is cancelled rather than guessing that you have stopped.").font(.caption).foregroundStyle(GaitTheme.muted)
                            }
                        }
                    }

                    GlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Privacy & data", systemImage: "lock.shield").font(.headline).foregroundStyle(GaitTheme.mint)
                            Text("Sessions are stored locally on this device. You can delete one recording from its report or clear the entire history. GaitSense is a research prototype, not a medical diagnostic tool.")
                                .font(.caption).foregroundStyle(GaitTheme.muted)
                        }
                    }
                }
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 16)
                .padding(.vertical, 18)
            }
            .background(GaitTheme.background.ignoresSafeArea())
            .onAppear {
                GaitThemeStore.shared.apply(palette: paletteRaw, darkMode: darkMode)
                speedThreshold = min(0.6, max(0.1, speedThreshold))
            }
            .onChange(of: paletteRaw) { _, value in
                GaitThemeStore.shared.apply(palette: value)
            }
            .onChange(of: darkMode) { _, value in
                GaitThemeStore.shared.apply(darkMode: value)
            }
            .onChange(of: speedThreshold) { _, value in
                let clamped = min(0.6, max(0.1, value))
                if clamped != value { speedThreshold = clamped }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                // Keep persisted values inside the currently supported 10–60 second range.
                // A fresh install uses 30 seconds; existing valid choices are preserved.
                if stationarySeconds < 10 || stationarySeconds > 60 {
                    stationarySeconds = 30
                }
            }
    }
}
