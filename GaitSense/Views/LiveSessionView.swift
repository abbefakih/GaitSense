import SwiftUI
import SwiftData
import MapKit
import UIKit

struct LiveSessionView: View {
    @ObservedObject private var themeStore = GaitThemeStore.shared
    @Environment(\.modelContext) private var context
    @StateObject private var viewModel = SessionViewModel()
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var showStopConfirmation = false
    @State private var showSessionHistory = false
    @Query(sort: \WalkingSession.startedAt, order: .reverse) private var savedSessions: [WalkingSession]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    VStack(spacing: 8) {
                        Text(viewModel.isPaused ? "SESSION PAUSED" : (viewModel.isRecording ? "LIVE SESSION" : "FIELD RECORDING")).font(.caption.bold()).tracking(2).foregroundStyle(GaitTheme.mint)
                        Text(timeString(viewModel.elapsed)).font(.system(size: 48, weight: .light, design: .rounded).monospacedDigit()).foregroundStyle(GaitTheme.primaryText)
                        Text(viewModel.isPaused ? "Stationary period excluded from active time" : viewModel.stateMessage).font(.caption).foregroundStyle(GaitTheme.muted)
                    }.padding(.top, 18)
                    if viewModel.isRecording {
                        HStack(spacing: 8) {
                            Image(systemName: viewModel.isPaused ? "pause.circle.fill" : "record.circle")
                                .foregroundStyle(viewModel.isPaused ? GaitTheme.amber : GaitTheme.mint)
                            Text(viewModel.mode.title + (viewModel.isPaused ? " · Paused" : " · Active"))
                                .font(.caption.bold()).foregroundStyle(GaitTheme.primaryText)
                            Spacer()
                            if viewModel.currentStationarySeconds > 0 {
                                Text("\(Int(viewModel.currentStationarySeconds)) / \(Int(TrackingPreferences.stationarySeconds)) sec")
                                    .font(.caption.monospacedDigit()).foregroundStyle(GaitTheme.muted)
                            }
                        }
                        .padding(10)
                        .background(GaitTheme.surface, in: Capsule())
                    }
                    // These are read-only measurements, deliberately styled as readouts rather
                    // than controls. The session-history action is separated below.
                    GlassCard {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 14),
                                            GridItem(.flexible(), spacing: 14)], spacing: 14) {
                            MetricReadout(title: "Steps", value: "\(viewModel.pedometer.steps)",
                                          unit: "count", symbol: "shoeprints.fill")
                            MetricReadout(title: "Mean cadence",
                                          value: String(format: "%.0f", viewModel.latestMetrics.cadence),
                                          unit: "steps/min", symbol: "metronome", tint: GaitTheme.cyan)
                            MetricReadout(title: "Distance",
                                          value: String(format: "%.2f", viewModel.latestMetrics.distanceMeters / 1000),
                                          unit: "km", symbol: "point.topleft.down.to.point.bottomright.curvepath",
                                          tint: GaitTheme.amber)
                            MetricReadout(title: "Elevation gain",
                                          value: viewModel.location.route.contains(where: {
                                              $0.verticalAccuracy > 0 && $0.verticalAccuracy <= 50
                                          }) ? String(format: "%.1f", viewModel.latestMetrics.elevationGain) : "—",
                                          unit: viewModel.location.route.contains(where: {
                                              $0.verticalAccuracy > 0 && $0.verticalAccuracy <= 50
                                          }) ? "m · GPS estimate" : "No altitude samples",
                                          symbol: "mountain.2.fill")
                            MetricReadout(title: "Step regularity",
                                          value: viewModel.latestMetrics.stepIntervalCV > 0
                                            ? String(format: "%.1f", viewModel.latestMetrics.stepIntervalCV) : "—",
                                          unit: "CV % · exploratory", symbol: "waveform.path")
                            MetricReadout(title: "Gait symmetry",
                                          value: "N/A",
                                          unit: "Requires left/right sensors", symbol: "figure.walk.motion",
                                          tint: GaitTheme.amber)
                        }
                    }

                    Button {
                        showSessionHistory = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.title3).foregroundStyle(GaitTheme.mint)
                                .frame(width: 40, height: 40)
                                .background(GaitTheme.mint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                            VStack(alignment: .leading, spacing: 3) {
                                Text("Session history").font(.subheadline.bold())
                                    .foregroundStyle(GaitTheme.primaryText)
                                Text("\(savedSessions.count) saved recording\(savedSessions.count == 1 ? "" : "s") · review or delete")
                                    .font(.caption).foregroundStyle(GaitTheme.muted)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").font(.caption.bold())
                                .foregroundStyle(GaitTheme.muted)
                        }
                        .padding(13)
                        .background(GaitTheme.surface, in: RoundedRectangle(cornerRadius: 17))
                        .overlay(RoundedRectangle(cornerRadius: 17).stroke(GaitTheme.border, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Opens saved walking sessions where you can review or delete individual recordings.")
                    Text("Symmetry is intentionally marked unavailable: a single phone cannot independently measure left- and right-leg timing. GaitSense reports step regularity instead of presenting a misleading symmetry score.")
                        .font(.caption2).foregroundStyle(GaitTheme.muted)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeading(title: "Route intelligence", subtitle: "GPS route preview · optional location data")
                            if viewModel.location.route.count > 1 {
                                Map {
                                    let coordinates = viewModel.location.route.map(\.coordinate)
                                    MapPolyline(coordinates: coordinates).stroke(GaitTheme.mint, lineWidth: 5)
                                    if let first = coordinates.first { Marker("Start", coordinate: first).tint(.green) }
                                    if let last = coordinates.last { Marker("Latest", coordinate: last).tint(.orange) }
                                    ForEach(viewModel.pauseEvents) { pause in
                                        Annotation("Pause", coordinate: pause.coordinate) {
                                            Image(systemName: "pause.fill")
                                                .font(.caption.bold()).foregroundStyle(.black)
                                                .padding(8).background(GaitTheme.amber, in: Circle())
                                        }
                                    }
                                }.frame(height: verticalSizeClass == .compact ? 160 : 220).clipShape(RoundedRectangle(cornerRadius: 16))
                            } else {
                                VStack(spacing: 8) {
                                    Image(systemName: "map").font(.title2).foregroundStyle(GaitTheme.muted)
                                    Text("Route tracking is optional").font(.subheadline.bold()).foregroundStyle(GaitTheme.primaryText)
                                    Text("Your walk is still recorded without GPS. Enable location to add a route and terrain analysis.")
                                        .font(.caption).foregroundStyle(GaitTheme.muted).multilineTextAlignment(.center)
                                    if viewModel.location.authorizationStatus == .authorizedWhenInUse {
                                        Button {
                                            viewModel.location.requestAlwaysPermission()
                                        } label: {
                                            Label("Enable background route tracking", systemImage: "location.fill")
                                                .font(.caption.bold())
                                        }
                                        .buttonStyle(.bordered)
                                        .tint(GaitTheme.mint)
                                        Text("For walks that continue with the screen locked, iOS may ask you to upgrade location access to Always.")
                                            .font(.caption2).foregroundStyle(GaitTheme.muted)
                                    }
                                    if viewModel.location.authorizationStatus == .notDetermined ||
                                        viewModel.location.authorizationStatus == .denied ||
                                        viewModel.location.authorizationStatus == .restricted {
                                        Button {
                                            if viewModel.location.authorizationStatus == .denied ||
                                                viewModel.location.authorizationStatus == .restricted {
                                                if let url = URL(string: UIApplication.openSettingsURLString) {
                                                    UIApplication.shared.open(url)
                                                }
                                            } else {
                                                viewModel.location.requestPermission()
                                            }
                                        } label: {
                                            Label(
                                                viewModel.location.authorizationStatus == .denied ||
                                                viewModel.location.authorizationStatus == .restricted
                                                    ? "Open iPhone Settings" : "Enable route tracking",
                                                systemImage: "location"
                                            )
                                            .font(.caption.bold())
                                        }
                                        .buttonStyle(.bordered)
                                        .tint(GaitTheme.mint)
                                    }
                                }
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: 150)
                                .padding(12)
                                .background(GaitTheme.elevated.opacity(0.55), in: RoundedRectangle(cornerRadius: 16))
                            }
                            Text(gpsStatusSummary)
                                .font(.caption2).foregroundStyle(GaitTheme.muted)
                        }
                    }
                    if case .error(let message) = viewModel.state {
                        Label(message, systemImage: "exclamationmark.triangle.fill").font(.footnote).foregroundStyle(GaitTheme.amber).frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Button {
                        if viewModel.isRecording {
                            showStopConfirmation = true
                        } else {
                            // GPS is optional: motion and pedometer recording work independently.
                            viewModel.start(context: context)
                        }
                    } label: {
                        Label(viewModel.isRecording ? "Finish & save walk" : "Start recording", systemImage: viewModel.isRecording ? "stop.fill" : "record.circle.fill")
                            .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 17)
                            .background(viewModel.isRecording ? GaitTheme.amber : GaitTheme.mint, in: Capsule())
                            .foregroundStyle(GaitTheme.background)
                    }
                    .confirmationDialog("Finish this session?", isPresented: $showStopConfirmation, titleVisibility: .visible) {
                        Button("Stop and save", role: .destructive) { viewModel.stop(context: context) }
                        Button("Continue recording", role: .cancel) { }
                    }
                    Text(viewModel.mode == .autoFinish
                         ? "The session is saved after \(Int(TrackingPreferences.stationarySeconds)) seconds of confirmed stillness. Reliable GPS updates are required for automatic finish; you can always finish manually."
                         : "Keep the phone consistently positioned during a test. GPS and barometric altitude are estimates and may vary.")
                        .font(.caption2).foregroundStyle(GaitTheme.muted).multilineTextAlignment(.center)
                }
                .frame(maxWidth: 900)
                .frame(maxWidth: .infinity)
                .padding(18)
            }
            .background(GaitTheme.background.ignoresSafeArea())
            .navigationTitle("Record").navigationBarTitleDisplayMode(.inline)
        }
        .sheet(isPresented: $showSessionHistory) {
            NavigationStack {
                HistoryView()
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
    }
    private var gpsStatusSummary: String {
        let permission: String
        switch viewModel.location.authorizationStatus {
        case .authorizedAlways: permission = "Background location enabled"
        case .authorizedWhenInUse: permission = "Location enabled while app is in use"
        case .denied: permission = "Location permission denied"
        case .restricted: permission = "Location permission restricted"
        case .notDetermined: permission = "Location permission not requested"
        @unknown default: permission = "Location permission unavailable"
        }
        let automaticStatus = viewModel.isRecording && viewModel.mode == .autoFinish &&
            viewModel.location.latestLocation == nil ? " · waiting for GPS fix for auto-finish" : ""
        return "\(permission) · \(viewModel.location.route.count) GPS samples · \(viewModel.pauseEvents.count) pauses\(automaticStatus)"
    }

    private func timeString(_ seconds: TimeInterval) -> String {
        let value = Int(seconds); return String(format: "%02d:%02d", value/60, value%60)
    }
}
