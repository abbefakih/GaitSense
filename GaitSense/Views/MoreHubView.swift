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
                Section("Learn & explore") {
                    NavigationLink {
                        MetricsGuideView()
                    } label: {
                        Label("Metrics & methodology", systemImage: "chart.xyaxis.line")
                    }
                    NavigationLink {
                        InteractiveLearningView()
                    } label: {
                        Label("Interactive 3D lab", systemImage: "cube.transparent")
                    }
                    NavigationLink {
                        UserGuideView()
                    } label: {
                        Label("User guide", systemImage: "book.closed")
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


struct MetricsGuideView: View {
    var body: some View {
        List {
            Section("Algorithms used in GaitSense") {
                metric("Step candidates",
                       "Device Motion acceleration magnitude is smoothed with a five-sample moving average. Local peaks above 0.13 are kept, with a 0.28 s refractory period. Candidate intervals outside 0.30–2.0 s are excluded.")
                metric("Outlier filtering",
                       "Median Absolute Deviation (MAD) is used to reject unusually long or short candidate intervals. This reduces outlier influence but cannot prove that each peak is a real foot contact.")
                metric("Cadence",
                       "Session cadence is the step count supplied by CMPedometer divided by active minutes. It is not calculated from the 3D animation or inferred from GPS.")
                metric("Step length",
                       "Estimated as session distance divided by step count. It is an average estimate, not a direct measurement of each individual step.")
                metric("Step-interval CV",
                       "CV = standard deviation of candidate step intervals divided by their mean, multiplied by 100. At least four valid intervals are required. Lower CV means less timing variation in the detected candidates; it is not a clinical gait-stability score.")
                metric("GPS validation",
                       "Positions must have valid coordinates and horizontal accuracy up to 35 m. Non-increasing timestamps and implausible movement above 8 m/s are rejected. These are engineering filters, not proof that every accepted point is correct.")
                metric("Elevation profile and gain",
                       "Usable GPS altitude samples are limited to vertical accuracy up to 25 m, smoothed with a five-sample median filter and shown relative to the first usable point (0 m). Gain/loss use a 2 m deadband to reduce small fluctuations. GPS altitude can still drift by several metres; short, nearly flat walks may therefore have an uncertain gain estimate.")
                metric("Terrain classification",
                       "Overlapping route windows are classified from filtered GPS altitude and distance. Grades of at least +3% are uphill, at most −3% are downhill, and values between them are flat. Segments without sufficient quality are omitted, not assumed flat.")
            }
            Section("How to read the charts") {
                metric("Insights speed",
                       "The session-level average is distance divided by active duration. The route detail speed profile uses valid GPS speed samples; missing or invalid samples should be treated as unavailable, not as zero speed.")
                metric("Terrain distribution",
                       "Percentages are based on the distance of classified segments only. Unclassified route distance is excluded from the percentage denominator.")
                metric("Elevation zero",
                       "The relative elevation chart starts at 0 m for the first usable altitude sample. This is a reference level for that walk, not sea level.")
            }
            Section("Limitations and responsible interpretation") {
                Text("Phone placement and orientation affect motion signals. Acceleration peaks are candidate events, not verified foot contacts. The 0.13 peak threshold and 0.28 s refractory period are implementation parameters that should be evaluated against manual step counts across different users and phone placements.")
                    .font(.subheadline)
                Text("GPS accuracy and GPS altitude vary with buildings, trees, weather and device conditions. A good horizontal GPS fix does not guarantee accurate altitude. Short walks may not contain enough valid samples for reliable trends. The filters reduce noise; they do not eliminate measurement error.")
                    .font(.subheadline)
                Text("The CoreLocation interface used by GaitSense provides location and accuracy estimates, not a dependable per-satellite list or signal-strength readout. The 3D satellite scene is therefore an educational illustration, not a live satellite display.")
                    .font(.subheadline)
                Text("Compare repeated walks under similar conditions and validate step count against manual counting, distance against a measured route, and elevation against a known reference where possible.")
                    .font(.subheadline)
                Text("GaitSense is an exploratory activity-analysis prototype, not a medical diagnostic tool.")
                    .font(.subheadline.bold())
            }
            Section("Privacy") {
                Text("Walking sessions are stored locally in the app. Apple Health is an optional integration and only accesses data the user authorizes.")
                    .font(.subheadline)
            }
        }
        .navigationTitle("Metrics & methodology")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func metric(_ title: String, _ description: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.headline)
            Text(description).font(.subheadline).foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

