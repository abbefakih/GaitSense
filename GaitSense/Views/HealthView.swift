import SwiftUI
import Charts

struct HealthView: View {
    @ObservedObject private var themeStore = GaitThemeStore.shared
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @StateObject private var health = HealthKitService()

    var body: some View {
        ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("Apple Health integration", systemImage: "heart.text.square.fill")
                                .font(.headline).foregroundStyle(GaitTheme.mint)
                            Text("Read-only access to supported walking metrics. Your health data stays under your control.")
                                .font(.caption).foregroundStyle(GaitTheme.muted)
                            Button {
                                Task { await health.requestAccess() }
                            } label: {
                                HStack {
                                    if health.isLoading { ProgressView().tint(GaitTheme.background) }
                                    Text(health.isLoading ? "Loading Health data…" : "Request / refresh Health access")
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .disabled(!health.isAvailable || health.isLoading)
                            .buttonStyle(.borderedProminent)
                            .tint(GaitTheme.mint)
                            .foregroundStyle(GaitTheme.background)
                            Text(health.statusMessage)
                                .font(.caption2).foregroundStyle(GaitTheme.muted)
                        }
                    }

                    SectionHeading(title: "Recent walking samples", subtitle: "Last 30 days · user-authorized data")
                    if health.metrics.isEmpty {
                        ContentUnavailableView(
                            health.isLoading ? "Loading Health data" : "No Health samples available",
                            systemImage: health.isLoading ? "hourglass" : "heart.slash",
                            description: Text("If you have walking data in Apple Health, grant GaitSense read access and refresh.")
                        ).frame(height: 180)
                    } else {
                        GlassCard {
                            Chart(health.metrics) { metric in
                                BarMark(
                                    x: .value("Date", metric.date),
                                    y: .value("Value", metric.value)
                                )
                                .foregroundStyle(by: .value("Metric", metric.title))
                            }
                            .frame(height: verticalSizeClass == .compact ? 160 : 230)
                            .chartLegend(position: .bottom)
                        }
                        ForEach(health.metrics) { metric in
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(metric.title).foregroundStyle(GaitTheme.primaryText)
                                    Text(metric.date.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption2).foregroundStyle(GaitTheme.muted)
                                }
                                Spacer()
                                Text(String(format: "%.2f %@", metric.value, metric.unit))
                                    .font(.headline.monospacedDigit()).foregroundStyle(GaitTheme.mint)
                            }
                            .padding(13)
                            .background(GaitTheme.surface, in: RoundedRectangle(cornerRadius: 14))
                        }
                    }
                }
                .frame(maxWidth: 1000)
                .frame(maxWidth: .infinity)
                .padding(18)
            }
            .background(GaitTheme.background)
            .navigationTitle("Health insights")
    }
}
