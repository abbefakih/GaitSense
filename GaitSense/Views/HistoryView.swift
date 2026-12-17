import SwiftUI
import SwiftData

struct HistoryView: View {
    @ObservedObject private var themeStore = GaitThemeStore.shared
    @Query(sort: \WalkingSession.startedAt, order: .reverse) private var sessions: [WalkingSession]
    @Environment(\.modelContext) private var context
    @State private var showDeleteConfirmation = false
    @State private var sessionPendingDelete: WalkingSession?
    @State private var deletionError: String?


    var body: some View {
        List {
            if sessions.isEmpty {
                ContentUnavailableView("No walking history", systemImage: "figure.walk",
                                       description: Text("Saved sessions will appear here. Start and save a walk to build your history."))
                    .listRowBackground(Color.clear)
            }

            ForEach(sessions) { session in
                HStack(spacing: 10) {
                    NavigationLink {
                        SessionReportDetailView(session: session)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: "figure.walk")
                                .font(.title2).foregroundStyle(GaitTheme.mint)
                                .frame(width: 42, height: 42)
                                .background(GaitTheme.elevated, in: RoundedRectangle(cornerRadius: 12))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(session.startedAt.formatted(date: .abbreviated, time: .shortened))
                                    .font(.subheadline.bold()).foregroundStyle(GaitTheme.primaryText)
                                Text(String(format: "%.2f km · %d steps · %.0f steps/min",
                                            session.distanceMeters / 1000, session.stepCount, session.cadence))
                                    .font(.caption).foregroundStyle(GaitTheme.muted)
                                Text("\(Int(session.durationSeconds / 60)) min · \(session.dataQuality)")
                                    .font(.caption2).foregroundStyle(GaitTheme.muted)
                            }
                        }
                        .padding(.vertical, 5)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Button(role: .destructive) {
                        sessionPendingDelete = session
                        showDeleteConfirmation = true
                    } label: {
                        Image(systemName: "trash")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.red)
                            .frame(width: 38, height: 38)
                            .background(Color.red.opacity(0.10), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Delete recording from \(session.startedAt.formatted(date: .abbreviated, time: .shortened))")
                }
                .listRowBackground(GaitTheme.surface)
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        sessionPendingDelete = session
                        showDeleteConfirmation = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(GaitTheme.background)
        .navigationTitle("Session history")
        .toolbar {
            if !sessions.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(role: .destructive) {
                        sessionPendingDelete = nil
                        showDeleteConfirmation = true
                    } label: {
                        Label("Delete all", systemImage: "trash")
                    }
                    .accessibilityLabel("Delete all recordings")
                }
            }
        }
        .confirmationDialog(
            sessionPendingDelete == nil ? "Delete all recordings?" : "Delete this recording?",
            isPresented: $showDeleteConfirmation,
            titleVisibility: .visible
        ) {
            if let target = sessionPendingDelete {
                Button("Delete recording", role: .destructive) {
                    context.delete(target)
                    do { try context.save() }
                    catch { deletionError = error.localizedDescription }
                    sessionPendingDelete = nil
                }
            } else {
                Button("Delete all history", role: .destructive) {
                    for session in sessions { context.delete(session) }
                    do { try context.save() }
                    catch { deletionError = error.localizedDescription }
                }
            }
            Button("Cancel", role: .cancel) { sessionPendingDelete = nil }
        } message: {
            if sessionPendingDelete == nil {
                Text("This permanently removes every saved walk from this device.")
            } else {
                Text("Only this selected walk, including its route and analysis, will be deleted.")
            }
        }
        .alert("Could not delete recordings", isPresented: Binding(
            get: { deletionError != nil },
            set: { if !$0 { deletionError = nil } }
        )) {
            Button("OK") { deletionError = nil }
        } message: {
            Text(deletionError ?? "Please try again.")
        }
    }
}

struct SessionDetailView: View {
    @ObservedObject private var themeStore = GaitThemeStore.shared
    let session: WalkingSession
    @State private var selectedTerrainSegment: TerrainSegment?
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(session.startedAt.formatted(date: .complete, time: .shortened))
                    .font(.headline).foregroundStyle(GaitTheme.primaryText)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 190), spacing: 10)], spacing: 10) {
                    MetricTile(title: "Distance", value: String(format: "%.2f", session.distanceMeters/1000), unit: "km", symbol: "point.topleft.down.to.point.bottomright.curvepath")
                    MetricTile(title: "Cadence", value: String(format: "%.0f", session.cadence), unit: "steps/min", symbol: "metronome")
                    MetricTile(title: "Step length", value: String(format: "%.2f", session.averageStepLength), unit: "m average", symbol: "ruler")
                    MetricTile(title: "Regularity CV", value: String(format: "%.1f", session.stepIntervalCV), unit: "%", symbol: "waveform.path")
                }
                GlassCard {
                    VStack(alignment: .leading, spacing: 8) {
                        SectionHeading(title: "Terrain breakdown")
                        if session.terrainSegments.isEmpty {
                            Text("No reliable altitude segments were available for this recording.")
                                .font(.caption).foregroundStyle(GaitTheme.muted)
                        } else {
                            ForEach(session.terrainSegments) { segment in
                                Button { selectedTerrainSegment = segment } label: {
                                    HStack(spacing: 10) {
                                        Image(systemName: segment.classification == .uphill ? "arrow.up.right" : segment.classification == .downhill ? "arrow.down.right" : "arrow.right")
                                            .foregroundStyle(segment.classification == .uphill ? GaitTheme.amber : segment.classification == .downhill ? GaitTheme.cyan : GaitTheme.mint)
                                            .frame(width: 30, height: 30)
                                            .background(GaitTheme.elevated, in: RoundedRectangle(cornerRadius: 9))
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(segment.classification.rawValue).font(.subheadline.weight(.semibold)).foregroundStyle(GaitTheme.primaryText)
                                            Text("\(segment.startDate.formatted(date: .omitted, time: .shortened)) – \(segment.endDate.formatted(date: .omitted, time: .shortened))")
                                                .font(.caption2).foregroundStyle(GaitTheme.muted)
                                        }
                                        Spacer(minLength: 4)
                                        VStack(alignment: .trailing, spacing: 3) {
                                            Text(String(format: "%+.1f%%", segment.meanGradePercent)).font(.caption.weight(.semibold)).foregroundStyle(GaitTheme.primaryText)
                                            Text(String(format: "%.0f m", segment.distanceMeters)).font(.caption2).foregroundStyle(GaitTheme.muted)
                                        }
                                        Image(systemName: "chevron.right").font(.caption2).foregroundStyle(GaitTheme.muted)
                                    }
                                    .padding(10)
                                    .background(GaitTheme.elevated, in: RoundedRectangle(cornerRadius: 13))
                                    .contentShape(RoundedRectangle(cornerRadius: 13))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                Text("Data quality: \(session.dataQuality)").font(.caption).foregroundStyle(GaitTheme.muted)
                Text("Average step length is estimated as distance divided by step count. It is not a direct measurement of each individual step.")
                    .font(.caption2).foregroundStyle(GaitTheme.muted)
            }
            .frame(maxWidth: 1000).frame(maxWidth: .infinity)
            .padding(18)
        }
        .background(GaitTheme.background)
        .navigationTitle("Session report")
        .sheet(item: $selectedTerrainSegment) { segment in
            NavigationStack {
                VStack(alignment: .leading, spacing: 16) {
                    Text(segment.classification.rawValue).font(.largeTitle.bold())
                    Text(String(format: "%+.1f%% average grade · %.0f m segment", segment.meanGradePercent, segment.distanceMeters))
                        .foregroundStyle(GaitTheme.muted)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        MetricReadout(title: "Cadence", value: segment.cadence > 0 ? String(format: "%.0f", segment.cadence) : "—", unit: "steps/min", symbol: "metronome")
                        MetricReadout(title: "Speed", value: segment.meanSpeed > 0 ? String(format: "%.2f", segment.meanSpeed) : "—", unit: "m/s", symbol: "speedometer")
                        MetricReadout(title: "Interval CV", value: segment.stepIntervalCV > 0 ? String(format: "%.1f", segment.stepIntervalCV) : "—", unit: "%", symbol: "waveform.path")
                        MetricReadout(title: "Distance", value: String(format: "%.0f", segment.distanceMeters), unit: "m", symbol: "point.topleft.down.to.point.bottomright.curvepath")
                    }
                    Text("Cadence and interval CV are exploratory estimates from candidate motion peaks. They are shown only when enough usable events exist and are not clinical gait measurements.")
                        .font(.footnote).foregroundStyle(GaitTheme.muted)
                    Spacer()
                }.padding(20).background(GaitTheme.background.ignoresSafeArea())
                    .navigationTitle("Segment analysis").navigationBarTitleDisplayMode(.inline)
                    .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Done") { selectedTerrainSegment = nil } } }
            }.presentationDetents([.medium, .large])
        }
    }
}
