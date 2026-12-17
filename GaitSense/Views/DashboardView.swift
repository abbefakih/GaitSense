import SwiftUI
import SwiftData
import Charts

struct DashboardView: View {
    @ObservedObject private var themeStore = GaitThemeStore.shared
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    private var chartHeight: CGFloat { verticalSizeClass == .compact ? 135 : 180 }
    @Query(sort: \WalkingSession.startedAt, order: .reverse) private var sessions: [WalkingSession]
    private var totalDistance: Double { sessions.reduce(0) { $0 + $1.distanceMeters } }
    private var validCadenceSessions: [WalkingSession] { sessions.filter { $0.cadence.isFinite && $0.cadence > 0 } }
    private var averageCadence: Double {
        let values = validCadenceSessions.map(\.cadence)
        return values.isEmpty ? 0 : values.reduce(0,+) / Double(values.count)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 210), spacing: 10)], spacing: 10) {
                        MetricTile(title: "Distance", value: String(format: "%.1f", totalDistance/1000), unit: "km total", symbol: "point.topleft.down.to.point.bottomright.curvepath")
                        MetricTile(title: "Sessions", value: "\(sessions.count)", unit: "recorded walks", symbol: "figure.walk", tint: GaitTheme.cyan)
                        MetricTile(title: "Mean cadence", value: String(format: "%.0f", averageCadence), unit: "steps / min", symbol: "metronome", tint: GaitTheme.amber)
                        MetricTile(title: "Elevation gain", value: String(format: "%.0f", sessions.reduce(0) { $0 + $1.elevationGain }), unit: "meters", symbol: "mountain.2.fill")
                    }
                    GlassCard {
                        VStack(alignment: .leading, spacing: 14) {
                            SectionHeading(title: "Cadence trajectory", subtitle: "Session-level trend · steps per minute")
                            if validCadenceSessions.isEmpty { emptyChart } else {
                                Chart(Array(validCadenceSessions.prefix(12).reversed())) { session in
                                    LineMark(x: .value("Date", session.startedAt), y: .value("Cadence", session.cadence))
                                        .interpolationMethod(.catmullRom).foregroundStyle(GaitTheme.mint).lineStyle(StrokeStyle(lineWidth: 3))
                                    PointMark(x: .value("Date", session.startedAt), y: .value("Cadence", session.cadence)).foregroundStyle(GaitTheme.cyan)
                                }.frame(height: chartHeight).chartYAxisLabel("steps/min")
                            }
                        }
                    }
                    GlassCard {
                        VStack(alignment: .leading, spacing: 8) {
                            Label("Research focus", systemImage: "scope").font(.headline).foregroundStyle(GaitTheme.mint)
                            Text("How do terrain, walking speed and elevation relate to cadence, step length and step regularity?")
                                .font(.subheadline).foregroundStyle(GaitTheme.primaryText).fixedSize(horizontal: false, vertical: true)
                            Text("GaitSense is a measurement and analysis prototype — not a medical diagnostic tool.")
                                .font(.caption2).foregroundStyle(GaitTheme.muted)
                        }
                    }
                }
                .frame(maxWidth: 1120)
                .frame(maxWidth: .infinity)
                .padding(18)
            }
            .background(GaitTheme.background.ignoresSafeArea())
            .navigationBarHidden(true)
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 5) {
                Text("GAITSENSE / LAB C").font(.caption2.bold()).tracking(2).foregroundStyle(GaitTheme.mint)
                Text("Movement,\nmeasured.").font(.system(size: 34, weight: .bold, design: .rounded)).foregroundStyle(GaitTheme.primaryText)
                Text("Your walking pattern, beyond the step count.").font(.caption).foregroundStyle(GaitTheme.muted)
            }
            Spacer()
            Image(systemName: "figure.walk.motion").font(.system(size: 54, weight: .light)).foregroundStyle(GaitTheme.mint)
        }.padding(.top, 12)
    }
    private var emptyChart: some View {
        VStack(spacing: 10) {
            Image(systemName: "chart.xyaxis.line").font(.system(size: 30, weight: .light)).foregroundStyle(GaitTheme.mint)
            Text(sessions.isEmpty ? "No sessions yet" : "No cadence data available")
                .font(.headline).foregroundStyle(GaitTheme.primaryText)
            Text(sessions.isEmpty
                 ? "Record your first walk to unlock personal gait analytics."
                 : "Your saved walks do not contain valid cadence measurements yet. Record a walk with step data to populate this chart.")
                .font(.caption).foregroundStyle(GaitTheme.muted).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 170)
        .padding(.horizontal, 12)
    }
}
