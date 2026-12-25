import SwiftUI
import SwiftData
import Charts

struct DashboardView: View {
    @ObservedObject private var themeStore = GaitThemeStore.shared
    @Query(sort: \WalkingSession.startedAt, order: .reverse) private var sessions: [WalkingSession]

    private var todaySessions: [WalkingSession] {
        sessions.filter { Calendar.current.isDateInToday($0.startedAt) }
    }
    private var todaySessionsChronological: [WalkingSession] {
        todaySessions.sorted { $0.startedAt < $1.startedAt }
    }
    private var todayDistance: Double { todaySessions.reduce(0) { $0 + $1.distanceMeters } }
    private var todaySteps: Int { todaySessions.reduce(0) { $0 + $1.stepCount } }
    private var todayDuration: Double { todaySessions.reduce(0) { $0 + $1.durationSeconds } }
    private var todayCadence: Double {
        let values = todaySessions.map(\.cadence).filter { $0.isFinite && $0 > 0 }
        return values.isEmpty ? 0 : values.reduce(0, +) / Double(values.count)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    header
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("TODAY").font(.caption.bold()).tracking(1.8).foregroundStyle(GaitTheme.mint)
                            Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "en_US"))))
                                .font(.title3.bold()).foregroundStyle(GaitTheme.primaryText)
                        }
                        Spacer()
                        Label("\(todaySessions.count) walks", systemImage: "figure.walk")
                            .font(.caption.bold()).foregroundStyle(GaitTheme.muted)
                    }
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        MetricTile(title: "Distance today", value: String(format: "%.2f", todayDistance / 1000), unit: "km", symbol: "figure.walk.motion")
                        MetricTile(title: "Steps today", value: todaySteps.formatted(), unit: "steps", symbol: "shoeprints.fill", tint: GaitTheme.cyan)
                        MetricTile(title: "Active time", value: durationText(todayDuration), unit: "today", symbol: "timer", tint: GaitTheme.amber)
                        MetricTile(title: "Mean cadence", value: todayCadence > 0 ? String(format: "%.0f", todayCadence) : "—", unit: "steps / min", symbol: "metronome")
                    }
                    if let latest = todaySessions.first {
                        GlassCard {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionHeading(title: "Latest walk", subtitle: latest.startedAt.formatted(date: .omitted, time: .shortened))
                                HStack(spacing: 0) {
                                    miniMetric("Distance", value: String(format: "%.2f km", latest.distanceMeters / 1000))
                                    miniMetric("Cadence", value: latest.cadence > 0 ? String(format: "%.0f /min", latest.cadence) : "—")
                                    miniMetric("Steps", value: latest.stepCount.formatted())
                                }
                                Text("Data quality: \(latest.dataQuality)")
                                    .font(.caption).foregroundStyle(GaitTheme.muted)
                            }
                        }
                    } else {
                        GlassCard {
                            VStack(alignment: .leading, spacing: 10) {
                                Label("Ready for today’s walk?", systemImage: "figure.walk")
                                    .font(.headline).foregroundStyle(GaitTheme.primaryText)
                                Text("Start a recording to see today’s distance, steps and walking metrics here.")
                                    .font(.subheadline).foregroundStyle(GaitTheme.muted)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    if !todaySessions.isEmpty {
                        GlassCard {
                            VStack(alignment: .leading, spacing: 12) {
                                SectionHeading(title: "Today’s walks", subtitle: "Each bar represents a saved walk")
                                Chart(Array(todaySessionsChronological.enumerated()), id: \.element.id) { item in
                                    BarMark(x: .value("Walk", "Walk \(item.offset + 1)"),
                                            y: .value("Distance", item.element.distanceMeters / 1000))
                                        .foregroundStyle(GaitTheme.mint.gradient)
                                        .cornerRadius(5)
                                }
                                .frame(height: 170)
                                .chartYAxisLabel("km")
                            }
                        }
                    }
                    Text("Walking metrics are estimates from your phone’s sensors and available activity data. They are intended for personal analysis, not medical assessment.")
                        .font(.caption2).foregroundStyle(GaitTheme.muted)
                        .padding(.horizontal, 2)
                }
                .frame(maxWidth: 760)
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
                Text("GAITSENSE").font(.caption2.bold()).tracking(2.2).foregroundStyle(GaitTheme.mint)
                Text("Movement,\nmeasured.")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundStyle(GaitTheme.primaryText)
                Text("Your walking pattern, beyond the step count.")
                    .font(.subheadline).foregroundStyle(GaitTheme.muted)
            }
            Spacer(minLength: 8)
            Image(systemName: "figure.walk.motion")
                .font(.system(size: 52, weight: .light)).foregroundStyle(GaitTheme.mint)
        }
        .padding(.top, 12)
    }

    private func miniMetric(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased()).font(.caption2.bold()).tracking(1).foregroundStyle(GaitTheme.muted)
            Text(value).font(.subheadline.bold().monospacedDigit()).foregroundStyle(GaitTheme.primaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func durationText(_ seconds: Double) -> String {
        guard seconds > 0 else { return "0 min" }
        let minutes = Int(seconds / 60)
        return minutes >= 60 ? String(format: "%dh %02dm", minutes / 60, minutes % 60) : "\(minutes) min"
    }
}
