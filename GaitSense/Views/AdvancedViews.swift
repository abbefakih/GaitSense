import SwiftUI
import SwiftData
import Charts
import MapKit
import Foundation

struct RouteExplorerView: View {
    @ObservedObject private var themeStore = GaitThemeStore.shared
    @Query(sort: \WalkingSession.startedAt, order: .reverse) private var sessions: [WalkingSession]
    @State private var position: MapCameraPosition = .automatic
    @State private var cameraRegion: MKCoordinateRegion?
    @State private var selectedID: UUID?

    private var mappedSessions: [WalkingSession] { sessions.filter { $0.route.count > 1 } }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if mappedSessions.isEmpty {
                    ContentUnavailableView(
                        "No GPS routes yet",
                        systemImage: "map",
                        description: Text("Record a walk outdoors with location access enabled. Saved routes will appear here.")
                    )
                } else {
                    Map(position: $position, interactionModes: .all) {
                        ForEach(mappedSessions) { session in
                            let points = session.route.map(\.coordinate)
                            MapPolyline(coordinates: points)
                                .stroke(session.id == selectedID ? GaitTheme.mint : GaitTheme.cyan.opacity(0.65),
                                        lineWidth: session.id == selectedID ? 6 : 3)
                            if let first = points.first {
                                Annotation("Start", coordinate: first) {
                                    Image(systemName: "flag.fill").foregroundStyle(.green)
                                        .padding(7).background(.black.opacity(0.8), in: Circle())
                                }
                            }
                            if let last = points.last {
                                Annotation("Finish", coordinate: last) {
                                    Image(systemName: "mappin.and.ellipse").foregroundStyle(GaitTheme.amber)
                                        .padding(7).background(.black.opacity(0.8), in: Circle())
                                }
                            }
                            if session.id == selectedID {
                                ForEach(session.pauseEvents) { pause in
                                    Annotation("Pause · \(Int(pause.durationSeconds)) sec", coordinate: pause.coordinate) {
                                        Image(systemName: "pause.fill")
                                            .font(.caption.bold()).foregroundStyle(.black)
                                            .padding(8).background(GaitTheme.amber, in: Circle())
                                    }
                                }
                            }
                        }
                    }
                    .mapStyle(.standard(elevation: .realistic))
                    .onMapCameraChange(frequency: .continuous) { context in
                        cameraRegion = context.region
                    }
                    .overlay(alignment: .topTrailing) {
                        VStack(spacing: 10) {
                            mapControl("plus.magnifyingglass") { zoom(by: 0.55) }
                            mapControl("minus.magnifyingglass") { zoom(by: 1.8) }
                            mapControl("scope") {
                                if let selected = sessions.first(where: { $0.id == selectedID }) ?? mappedSessions.first {
                                    fit(selected)
                                }
                            }
                        }
                        .padding(12)
                    }
                    .overlay(alignment: .bottom) {
                        if let selected = sessions.first(where: { $0.id == selectedID }) ?? mappedSessions.first {
                            GlassCard {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(selected.startedAt.formatted(date: .abbreviated, time: .shortened))
                                            .font(.headline).foregroundStyle(GaitTheme.primaryText)
                                        Text(String(format: "%.2f km · %.0f steps · %.0f m gain",
                                                    selected.distanceMeters / 1000,
                                                    Double(selected.stepCount), selected.elevationGain))
                                            .font(.caption).foregroundStyle(GaitTheme.muted)
                                    }
                                    Spacer()
                                    Button("Fit route") { fit(selected) }
                                        .font(.caption.bold()).buttonStyle(.borderedProminent)
                                        .tint(GaitTheme.mint).foregroundStyle(GaitTheme.background)
                                }
                            }
                            .padding()
                        }
                    }
                    .onAppear {
                        if let first = mappedSessions.first {
                            selectedID = first.id
                            fit(first)
                        }
                    }
                }
                if !mappedSessions.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ForEach(mappedSessions) { session in
                                Button {
                                    selectedID = session.id
                                    fit(session)
                                } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(session.startedAt.formatted(date: .abbreviated, time: .shortened))
                                            .font(.caption.bold())
                                        Text(String(format: "%.2f km", session.distanceMeters / 1000))
                                            .font(.caption2)
                                    }
                                    .padding(12)
                                    .background(session.id == selectedID ? GaitTheme.mint.opacity(0.2) : GaitTheme.surface,
                                                in: RoundedRectangle(cornerRadius: 14))
                                }
                                .buttonStyle(.plain)
                                .foregroundStyle(GaitTheme.primaryText)
                            }
                        }.padding()
                    }
                }
            }
            .background(GaitTheme.background)
            .navigationTitle("Route explorer")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func mapControl(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.headline).foregroundStyle(GaitTheme.primaryText)
                .frame(width: 42, height: 42).background(.black.opacity(0.75), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
            symbol == "plus.magnifyingglass" ? "Zoom in" :
            symbol == "minus.magnifyingglass" ? "Zoom out" : "Fit selected route"
        )
    }

    private func zoom(by factor: Double) {
        let current = cameraRegion ?? position.region ?? selectedRouteRegion
        guard let current else { return }
        withAnimation(.easeInOut(duration: 0.25)) {
            position = .region(MKCoordinateRegion(
                center: current.center,
                span: MKCoordinateSpan(latitudeDelta: max(0.001, current.span.latitudeDelta * factor),
                                       longitudeDelta: max(0.001, current.span.longitudeDelta * factor)
                )
            ))
        }
    }

    private var selectedRouteRegion: MKCoordinateRegion? {
        guard let session = sessions.first(where: { $0.id == selectedID }) ?? mappedSessions.first else { return nil }
        let coordinates = session.route.map(\.coordinate)
        let latitudes = coordinates.map(\.latitude)
        let longitudes = coordinates.map(\.longitude)
        guard let minLat = latitudes.min(), let maxLat = latitudes.max(),
              let minLon = longitudes.min(), let maxLon = longitudes.max() else { return nil }
        let latSpan = max(0.002, (maxLat - minLat) * 1.8)
        let lonSpan = max(0.002, (maxLon - minLon) * 1.8)
        return MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2,
                                            longitude: (minLon + maxLon) / 2),
            span: MKCoordinateSpan(latitudeDelta: latSpan, longitudeDelta: lonSpan)
        )
    }

    private func fit(_ session: WalkingSession) {
        let coords = session.route.map(\.coordinate)
        guard let first = coords.first else { return }
        let minLat = coords.map(\.latitude).min() ?? first.latitude
        let maxLat = coords.map(\.latitude).max() ?? first.latitude
        let minLon = coords.map(\.longitude).min() ?? first.longitude
        let maxLon = coords.map(\.longitude).max() ?? first.longitude
        let region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: (minLat + maxLat) / 2, longitude: (minLon + maxLon) / 2),
            span: MKCoordinateSpan(latitudeDelta: max(0.005, (maxLat - minLat) * 1.8),
                                   longitudeDelta: max(0.005, (maxLon - minLon) * 1.8))
        )
        withAnimation(.easeInOut) { position = .region(region) }
    }
}

private struct TerrainTotal: Identifiable {
    let name: String
    let distance: Double
    var id: String { name }
}

private struct WeeklyWalkingSummary: Identifiable {
    let weekStart: Date
    let distanceKilometers: Double
    var id: Date { weekStart }
}

struct AnalyticsLabView: View {
    @ObservedObject private var themeStore = GaitThemeStore.shared
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    private var chartHeight: CGFloat { verticalSizeClass == .compact ? 145 : 190 }
    @Query(sort: \WalkingSession.startedAt, order: .forward) private var sessions: [WalkingSession]
    @State private var selectedSpeedWalk: String?
    @State private var selectedRegularityWalk: String?
    @State private var selectedElevationWalk: String?
    @State private var selectedScatterDistance: Double?
    @State private var selectedWeek: Date?
    private var usable: [WalkingSession] { sessions.filter { $0.stepCount > 0 || $0.distanceMeters > 0 } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    SectionHeading(title: "Analytics lab", subtitle: "Explore performance, consistency and terrain")
                    HStack(spacing: 10) {
                        MetricTile(title: "Avg. speed", value: String(format: "%.2f", mean(\.averageSpeed)), unit: "m/s", symbol: "speedometer")
                        MetricTile(title: "Step length", value: String(format: "%.2f", mean(\.averageStepLength)), unit: "m · estimated", symbol: "ruler", tint: GaitTheme.cyan)
                    }
                    GlassCard {
                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeading(title: "4-week comparison", subtitle: "Last 28 days compared with the previous 28 days")
                            HStack(spacing: 12) {
                                periodMetric("Distance", value: periodDistance(currentPeriod), previous: periodDistance(previousPeriod), unit: "km", decimals: 1)
                                periodMetric("Walks", value: Double(currentPeriod.count), previous: Double(previousPeriod.count), unit: "sessions", decimals: 0)
                                periodMetric("Steps", value: Double(currentPeriod.reduce(0) { $0 + $1.stepCount }), previous: Double(previousPeriod.reduce(0) { $0 + $1.stepCount }), unit: "steps", decimals: 0)
                            }
                        }
                    }
                    chartCard("Weekly distance · last 8 weeks", detail: "A longer-term view of recorded walking distance") {
                        Chart(weeklySummaries) { week in
                            BarMark(
                                x: .value("Week", week.weekStart, unit: .weekOfYear),
                                y: .value("Distance", week.distanceKilometers)
                            )
                            .foregroundStyle(GaitTheme.mint.gradient)
                            .cornerRadius(5)
                        }
                        .frame(height: chartHeight)
                        .chartYAxisLabel("km")
                        .chartXSelection(value: $selectedWeek)
                        if let selectedWeek,
                           let selected = weeklySummaries.min(by: {
                               abs($0.weekStart.timeIntervalSince(selectedWeek)) <
                               abs($1.weekStart.timeIntervalSince(selectedWeek))
                           }) {
                            HStack {
                                Text(selected.weekStart.formatted(.dateTime.day().month()))
                                    .font(.caption.bold()).foregroundStyle(GaitTheme.primaryText)
                                Spacer()
                                Text(String(format: "%.2f km", selected.distanceKilometers))
                                    .font(.caption.bold().monospacedDigit()).foregroundStyle(GaitTheme.mint)
                            }
                            .padding(10)
                            .background(GaitTheme.elevated, in: RoundedRectangle(cornerRadius: 12))
                        } else {
                            chartTapHint
                        }
                    }
                    chartCard("Cadence over time", detail: "Steps per minute · per saved walk") {
                        Chart(usable) { s in
                            LineMark(x: .value("Date", s.startedAt), y: .value("Cadence", s.cadence))
                                .foregroundStyle(GaitTheme.mint).interpolationMethod(.catmullRom)
                            PointMark(x: .value("Date", s.startedAt), y: .value("Cadence", s.cadence))
                                .foregroundStyle(GaitTheme.cyan)
                        }.frame(height: chartHeight).chartYAxisLabel("steps/min")
                    }
                    chartCard("Walking speed by session", detail: "Average speed for each saved walk · m/s") {
                        Chart(Array(usable.enumerated()), id: \.element.id) { item in
                            BarMark(
                                x: .value("Walk", "Walk \(item.offset + 1)"),
                                y: .value("Speed", item.element.averageSpeed)
                            )
                            .foregroundStyle(GaitTheme.cyan.gradient)
                            .cornerRadius(5)
                        }
                        .frame(height: chartHeight)
                        .chartYAxisLabel("m/s")
                        .chartLegend(.hidden)
                        .chartXSelection(value: $selectedSpeedWalk)
                        if let selectedSpeedWalk,
                           let index = walkIndex(selectedSpeedWalk),
                           usable.indices.contains(index) {
                            selectedWalkDetail(usable[index], label: selectedSpeedWalk,
                                               primary: "Average speed", value: String(format: "%.2f m/s", usable[index].averageSpeed))
                        } else {
                            chartTapHint
                        }
                    }
                    chartCard("Step regularity by session", detail: "Step-interval coefficient of variation · lower values indicate more consistent timing") {
                        let regularitySessions = usable.filter { $0.stepIntervalCV > 0 }
                        Chart(Array(regularitySessions.enumerated()), id: \.element.id) { item in
                            BarMark(
                                x: .value("Walk", "Walk \(item.offset + 1)"),
                                y: .value("CV", item.element.stepIntervalCV)
                            )
                            .foregroundStyle(GaitTheme.amber.gradient)
                            .cornerRadius(5)
                        }
                        .frame(height: chartHeight)
                        .chartYAxisLabel("CV · %")
                        .chartLegend(.hidden)
                        .chartXSelection(value: $selectedRegularityWalk)
                        if let selectedRegularityWalk,
                           let index = walkIndex(selectedRegularityWalk) {
                            let regularitySessions = usable.filter { $0.stepIntervalCV > 0 }
                            if regularitySessions.indices.contains(index) {
                                selectedWalkDetail(regularitySessions[index], label: selectedRegularityWalk,
                                                   primary: "Step interval CV", value: String(format: "%.1f%%", regularitySessions[index].stepIntervalCV))
                            }
                        } else {
                            chartTapHint
                        }
                    }
                    chartCard("Elevation gain by session", detail: "Positive elevation change recorded during each saved walk · meters") {
                        Chart(Array(usable.enumerated()), id: \.element.id) { item in
                            BarMark(
                                x: .value("Walk", "Walk \(item.offset + 1)"),
                                y: .value("Elevation", item.element.elevationGain)
                            )
                            .foregroundStyle(GaitTheme.mint.gradient)
                            .cornerRadius(5)
                        }
                        .frame(height: chartHeight)
                        .chartYAxisLabel("meters")
                        .chartLegend(.hidden)
                        .chartXSelection(value: $selectedElevationWalk)
                        if let selectedElevationWalk,
                           let index = walkIndex(selectedElevationWalk),
                           usable.indices.contains(index) {
                            selectedWalkDetail(usable[index], label: selectedElevationWalk,
                                               primary: "Elevation gain", value: String(format: "%.1f m", usable[index].elevationGain))
                        } else {
                            chartTapHint
                        }
                    }
                    chartCard("Distance vs. cadence", detail: "Each point represents one saved walk") {
                        Chart(Array(usable.enumerated()), id: \.element.id) { item in
                            PointMark(x: .value("Distance", item.element.distanceMeters / 1000),
                                      y: .value("Cadence", item.element.cadence))
                                .foregroundStyle(GaitTheme.cyan)
                                .symbolSize(90)
                                .annotation(position: .top, spacing: 5) {
                                    Text("W\\(item.offset + 1)")
                                        .font(.caption2.bold())
                                        .foregroundStyle(GaitTheme.primaryText)
                                }
                        }.frame(height: chartHeight)
                            .chartXAxisLabel("Distance · km")
                            .chartYAxisLabel("Steps/min")
                            .chartXSelection(value: $selectedScatterDistance)
                        if let selectedScatterDistance,
                           let selected = usable.min(by: { abs($0.distanceMeters / 1000 - selectedScatterDistance) < abs($1.distanceMeters / 1000 - selectedScatterDistance) }) {
                            selectedWalkDetail(selected,
                                               label: "Selected walk",
                                               primary: "Distance · cadence",
                                               value: String(format: "%.2f km · %.0f steps/min", selected.distanceMeters / 1000, selected.cadence))
                        } else {
                            chartTapHint
                        }
                    }
                    chartCard("Terrain distribution", detail: "Distance classified by estimated route grade") {
                        let totals = terrainTotals
                        if totals.isEmpty {
                            ContentUnavailableView("Terrain data unavailable", systemImage: "mountain.2",
                                                   description: Text("Terrain needs a route with reliable altitude readings. A walk without GPS or altitude data is still saved; it is not classified as flat terrain."))
                                .frame(height: 130)
                        } else {
                            let totalDistance = totals.reduce(0) { $0 + $1.distance }
                            VStack(spacing: 12) {
                                Chart(totals) { item in
                                    SectorMark(angle: .value("Distance", item.distance),
                                               innerRadius: .ratio(0.62), angularInset: 3)
                                        .foregroundStyle(by: .value("Terrain", item.name))
                                        .annotation(position: .overlay) {
                                            Text(String(format: "%.0f%%", item.distance / totalDistance * 100))
                                                .font(.caption2.bold()).foregroundStyle(.white)
                                                .shadow(color: .black.opacity(0.55), radius: 2)
                                        }
                                }
                                .frame(height: chartHeight)
                                .chartForegroundStyleScale([
                                    "Flat": GaitTheme.cyan,
                                    "Uphill": GaitTheme.mint,
                                    "Downhill": GaitTheme.amber,
                                    "Unknown": GaitTheme.muted
                                ])
                                VStack(spacing: 8) {
                                    ForEach(totals) { item in
                                        HStack {
                                            Circle().fill(terrainColor(item.name)).frame(width: 8, height: 8)
                                            Text(item.name).font(.caption).foregroundStyle(GaitTheme.muted)
                                            Spacer()
                                            Text(String(format: "%.0f%%", item.distance / totalDistance * 100))
                                                .font(.caption.bold().monospacedDigit()).foregroundStyle(GaitTheme.primaryText)
                                            Text(String(format: "%.0f m", item.distance))
                                                .font(.caption2.monospacedDigit()).foregroundStyle(GaitTheme.muted)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Text("Analysis note: step length is estimated as distance divided by steps. Step-interval CV is an exploratory regularity measure, not a clinical stability score.")
                        .font(.caption2).foregroundStyle(GaitTheme.muted)
                }
                .frame(maxWidth: 1120)
                .frame(maxWidth: .infinity)
                .padding(18)
            }
            .background(GaitTheme.background.ignoresSafeArea())
            .navigationTitle("Insights").navigationBarTitleDisplayMode(.inline)
        }
    }

    private var chartTapHint: some View {
        Label("Tap a bar or point to inspect that walk’s exact values.", systemImage: "hand.tap")
            .font(.caption).foregroundStyle(GaitTheme.muted)
            .padding(.top, 2)
    }

    private func walkIndex(_ label: String) -> Int? {
        guard label.hasPrefix("Walk "),
              let number = Int(label.replacingOccurrences(of: "Walk ", with: "")),
              number > 0 else { return nil }
        return number - 1
    }

    private func selectedWalkDetail(_ session: WalkingSession, label: String,
                                    primary: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack {
                Label(label, systemImage: "figure.walk")
                    .font(.subheadline.bold()).foregroundStyle(GaitTheme.mint)
                Spacer()
                Text(session.startedAt.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption2).foregroundStyle(GaitTheme.muted)
            }
            HStack {
                detailValue("Distance", String(format: "%.2f km", session.distanceMeters / 1000))
                detailValue("Steps", session.stepCount.formatted())
                detailValue(primary, value)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GaitTheme.elevated, in: RoundedRectangle(cornerRadius: 14))
    }

    private func detailValue(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.caption2).foregroundStyle(GaitTheme.muted)
            Text(value).font(.caption.bold().monospacedDigit()).foregroundStyle(GaitTheme.primaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var currentPeriod: [WalkingSession] {
        let start = Calendar.current.date(byAdding: .day, value: -28, to: Date()) ?? .distantPast
        return usable.filter { $0.startedAt >= start }
    }

    private var previousPeriod: [WalkingSession] {
        let calendar = Calendar.current
        let now = Date()
        let currentStart = calendar.date(byAdding: .day, value: -28, to: now) ?? .distantPast
        let previousStart = calendar.date(byAdding: .day, value: -56, to: now) ?? .distantPast
        return usable.filter { $0.startedAt >= previousStart && $0.startedAt < currentStart }
    }

    private func periodDistance(_ items: [WalkingSession]) -> Double {
        items.reduce(0) { $0 + $1.distanceMeters } / 1000
    }

    private var weeklySummaries: [WeeklyWalkingSummary] {
        let calendar = Calendar.current
        let currentWeek = calendar.dateInterval(of: .weekOfYear, for: Date())?.start ?? Date()
        return (0..<8).reversed().compactMap { offset in
            guard let start = calendar.date(byAdding: .weekOfYear, value: -offset, to: currentWeek),
                  let end = calendar.date(byAdding: .weekOfYear, value: 1, to: start) else { return nil }
            let items = usable.filter { $0.startedAt >= start && $0.startedAt < end }
            return WeeklyWalkingSummary(
                weekStart: start,
                distanceKilometers: periodDistance(items)
            )
        }
    }

    @ViewBuilder
    private func periodMetric(_ title: String, value: Double, previous: Double,
                              unit: String, decimals: Int) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.caption.bold()).foregroundStyle(GaitTheme.muted)
            Text(String(format: "%.*f", decimals, value))
                .font(.title3.bold().monospacedDigit()).foregroundStyle(GaitTheme.primaryText)
            Text(unit).font(.caption2).foregroundStyle(GaitTheme.muted)
            if previous > 0 {
                let change = (value - previous) / previous * 100
                Text(String(format: "%+.0f%% vs prior 4 weeks", change))
                    .font(.caption2.bold())
                    .foregroundStyle(change >= 0 ? GaitTheme.mint : GaitTheme.amber)
            } else {
                Text("No prior baseline").font(.caption2).foregroundStyle(GaitTheme.muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(9)
        .background(GaitTheme.elevated, in: RoundedRectangle(cornerRadius: 12))
    }

    private func chartCard<Content: View>(_ title: String, detail: String,
                                          @ViewBuilder content: () -> Content) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeading(title: title, subtitle: detail)
                if usable.isEmpty {
                    ContentUnavailableView("Not enough data", systemImage: "chart.xyaxis.line",
                                           description: Text("Save a walk to populate this chart."))
                        .frame(height: 130)
                } else { content() }
            }
        }
    }

    private func mean(_ keyPath: KeyPath<WalkingSession, Double>) -> Double {
        let values = usable.map { $0[keyPath: keyPath] }.filter { $0 > 0 }
        return values.isEmpty ? 0 : values.reduce(0, +) / Double(values.count)
    }

    private func terrainColor(_ name: String) -> Color {
        switch name {
        case "Flat": return GaitTheme.cyan
        case "Uphill": return GaitTheme.mint
        case "Downhill": return GaitTheme.amber
        default: return GaitTheme.muted
        }
    }

    private var terrainTotals: [TerrainTotal] {
        let segments = usable.flatMap(\.terrainSegments)
        return TerrainType.allCases.compactMap { type in
            let total = segments.filter { $0.classification == type }.reduce(0) { $0 + $1.distanceMeters }
            return total > 0 ? TerrainTotal(name: type.rawValue, distance: total) : nil
        }
    }
}

struct SessionReportDetailView: View {
    @ObservedObject private var themeStore = GaitThemeStore.shared
    let session: WalkingSession
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var position: MapCameraPosition = .automatic
    @State private var confirmDelete = false
    @State private var deleteError: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 210), spacing: 10)], spacing: 10) {
                    MetricTile(title: "Distance", value: String(format: "%.2f", session.distanceMeters / 1000), unit: "km", symbol: "point.topleft.down.to.point.bottomright.curvepath")
                    MetricTile(title: "Steps", value: "\(session.stepCount)", unit: "count", symbol: "shoeprints.fill", tint: GaitTheme.cyan)
                    MetricTile(title: "Cadence", value: String(format: "%.0f", session.cadence), unit: "steps/min", symbol: "metronome", tint: GaitTheme.amber)
                    MetricTile(title: "Elevation", value: String(format: "%.0f", session.elevationGain), unit: "m gain", symbol: "mountain.2.fill")
                }
                GlassCard {
                    VStack(alignment: .leading, spacing: 10) {
                        SectionHeading(title: "Interactive route", subtitle: "Pinch to zoom · drag to pan")
                        if session.route.count > 1 {
                            Map(position: $position, interactionModes: .all) {
                                MapPolyline(coordinates: session.route.map(\.coordinate))
                                    .stroke(GaitTheme.mint, lineWidth: 5)
                                if let first = session.route.first {
                                    Marker("Start", coordinate: first.coordinate).tint(.green)
                                }
                                if let last = session.route.last {
                                    Marker("Finish", coordinate: last.coordinate).tint(.orange)
                                }
                                ForEach(session.pauseEvents) { pause in
                                    Annotation("Pause · \(Int(pause.durationSeconds)) sec", coordinate: pause.coordinate) {
                                        Image(systemName: "pause.fill")
                                            .font(.caption.bold()).foregroundStyle(.black)
                                            .padding(7).background(GaitTheme.amber, in: Circle())
                                    }
                                }
                            }
                            .mapStyle(.standard(elevation: .realistic))
                            .frame(height: verticalSizeClass == .compact ? 210 : 280).clipShape(RoundedRectangle(cornerRadius: 18))
                            .onAppear { position = .automatic }
                        } else {
                            ContentUnavailableView("No route recorded", systemImage: "location.slash",
                                                   description: Text("This walk has no usable GPS samples."))
                        }
                    }
                }
                chart("Elevation profile", subtitle: "Relative GPS altitude · median filtered · start = 0 m") {
                    let elevationPoints = RouteElevationAnalysis.profile(from: session.route)
                    if elevationPoints.count >= 3 {
                        Chart {
                            RuleMark(y: .value("Start level", 0))
                                .foregroundStyle(GaitTheme.muted.opacity(0.65))
                                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                            ForEach(elevationPoints) { point in
                                AreaMark(x: .value("Sample", point.id),
                                         y: .value("Relative altitude", point.relativeAltitude))
                                    .foregroundStyle(GaitTheme.mint.opacity(0.16))
                                LineMark(x: .value("Sample", point.id),
                                         y: .value("Relative altitude", point.relativeAltitude))
                                    .foregroundStyle(GaitTheme.mint)
                            }
                        }
                        .frame(height: verticalSizeClass == .compact ? 130 : 180)
                        .chartYAxisLabel("m from start")
                    } else {
                        Text("Not enough accurate altitude samples for a reliable profile.")
                            .font(.caption).foregroundStyle(GaitTheme.muted)
                            .frame(height: 90)
                    }
                }
                chart("Speed along route", subtitle: "Valid GPS speed samples · gaps are omitted") {
                    let validSpeeds = session.route.enumerated().filter {
                        $0.element.speed.isFinite && $0.element.speed >= 0 && $0.element.speed <= 8
                    }
                    if validSpeeds.count >= 2 {
                        Chart {
                            ForEach(validSpeeds, id: \.offset) { index, point in
                                LineMark(x: .value("Sample", index), y: .value("Speed", point.speed))
                                    .foregroundStyle(GaitTheme.cyan)
                            }
                        }
                        .frame(height: verticalSizeClass == .compact ? 120 : 160)
                        .chartYAxisLabel("m/s")
                    } else {
                        Text("Not enough valid GPS speed samples.")
                            .font(.caption).foregroundStyle(GaitTheme.muted)
                            .frame(height: 90)
                    }
                }
                GlassCard {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Data quality").font(.headline).foregroundStyle(GaitTheme.primaryText)
                        Text(session.dataQuality).font(.subheadline).foregroundStyle(GaitTheme.muted)
                        Text("Duration: \(Int(session.durationSeconds / 60)) min · GPS points: \(session.route.count) · Step interval CV: \(session.stepIntervalCV > 0 ? String(format: "%.1f%%", session.stepIntervalCV) : "Unavailable")")
                            .font(.caption).foregroundStyle(GaitTheme.muted)
                    }
                }
            }.padding(18)
        }
        .background(GaitTheme.background.ignoresSafeArea())
        .frame(maxWidth: 1120)
        .frame(maxWidth: .infinity)
        .navigationTitle(session.startedAt.formatted(date: .abbreviated, time: .shortened))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .destructive) { confirmDelete = true } label: { Image(systemName: "trash") }
                    .accessibilityLabel("Delete this recording")
            }
        }
        .confirmationDialog("Delete this recording?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete recording", role: .destructive) {
                modelContext.delete(session)
                do {
                    try modelContext.save()
                    dismiss()
                } catch {
                    deleteError = error.localizedDescription
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This permanently deletes this walk and its route and analysis data.")
        }
        .alert("Could not delete recording", isPresented: Binding(
            get: { deleteError != nil },
            set: { if !$0 { deleteError = nil } }
        )) {
            Button("OK") { deleteError = nil }
        } message: {
            Text(deleteError ?? "Please try again.")
        }
    }

    private func chart<Content: View>(_ title: String, subtitle: String,
                                      @ViewBuilder content: () -> Content) -> some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeading(title: title, subtitle: subtitle)
                if session.route.count > 1 { content() }
                else { Text("No route samples available").font(.caption).foregroundStyle(GaitTheme.muted).frame(height: 90) }
            }
        }
    }
}
