import Foundation
import SwiftUI
import SwiftData
import CoreLocation

@MainActor
final class SessionViewModel: ObservableObject {
    enum State: Equatable { case idle, recording, saving, error(String) }

    @Published private(set) var state: State = .idle
    @Published private(set) var elapsed: TimeInterval = 0
    @Published private(set) var latestMetrics = GaitMetrics()
    @Published private(set) var terrainSegments: [TerrainSegment] = []
    @Published private(set) var statusMessage = "Ready to record"
    @Published private(set) var isPaused = false
    @Published private(set) var pauseEvents: [PauseEvent] = []
    @Published private(set) var currentStationarySeconds: TimeInterval = 0

    let motion = MotionService()
    let location = LocationService()
    let pedometer = PedometerService()
    let altimeter = AltimeterService()

    private var startedAt: Date?
    private var timer: Timer?
    private var stationarySince: Date?
    private var currentPauseStart: Date?
    private var accumulatedPause: TimeInterval = 0
    private var modelContext: ModelContext?
    private var activeMode: TrackingMode = .standard
    private var stationaryThreshold: TimeInterval = 30
    private var speedThreshold: Double = 0.5
    private var hasDetectedMovement = false
    private let maximumStationaryGPSAge: TimeInterval = 45
    private var currentPauseCoordinate: CLLocationCoordinate2D?

    var isRecording: Bool { state == .recording }
    var isSaving: Bool { state == .saving }
    var stateMessage: String {
        if case .error(let message) = state { return message }
        return statusMessage
    }
    var mode: TrackingMode { activeMode }

    func start(context: ModelContext) {
        guard state == .idle else { return }
        do {
            try motion.start()
            _ = location.startIfAuthorized()
            location.onLocationUpdate = { [weak self] _ in
                // Core Location can wake an Always-authorized app for background updates.
                // Evaluate the inactivity rule on those callbacks too, not only on a UI timer.
                self?.tick()
            }
            pedometer.start()
            altimeter.start()

            modelContext = context
            activeMode = TrackingPreferences.mode
            stationaryThreshold = TrackingPreferences.stationarySeconds
            speedThreshold = TrackingPreferences.speedThreshold
            startedAt = Date()
            elapsed = 0
            accumulatedPause = 0
            stationarySince = nil
            currentPauseStart = nil
            currentPauseCoordinate = nil
            isPaused = false
            pauseEvents = []
            currentStationarySeconds = 0
            hasDetectedMovement = false
            latestMetrics = GaitMetrics()
            terrainSegments = []
            if activeMode == .autoFinish {
                statusMessage = "Auto-finish needs fresh GPS and confirmed movement first; saves after \(Int(stationaryThreshold)) seconds of stillness"
            } else {
                statusMessage = location.lastError ?? "Recording motion and activity data"
            }
            state = .recording
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                Task { @MainActor in self?.tick() }
            }
        } catch {
            stopAllSensors()
            state = .error(error.localizedDescription)
        }
    }

    func stop(context: ModelContext? = nil) {
        guard state == .recording, let startedAt else { return }
        state = .saving
        timer?.invalidate()
        timer = nil
        let endedAt = Date()

        // In auto-finish mode the final stationary detection window is not active walking time.
        if activeMode == .autoFinish, let stationarySince {
            accumulatedPause += max(0, endedAt.timeIntervalSince(stationarySince))
            appendPauseEvent(start: stationarySince, end: endedAt,
                             coordinate: location.latestLocation?.coordinate ?? location.route.last?.coordinate)
        }
        // If the user manually ends an auto-pause session while paused, exclude the full pause.
        if activeMode == .autoPause, let currentPauseStart {
            accumulatedPause += max(0, endedAt.timeIntervalSince(currentPauseStart))
            closePause(at: endedAt)
        }

        let activeDuration = max(0, endedAt.timeIntervalSince(startedAt) - accumulatedPause)
        elapsed = activeDuration
        stopAllSensors()

        let validatedRoute = RouteDataValidator.validate(location.route).samples
        // CMPedometer distance is preferred when present; validated GPS distance is the fallback.
        let distance = pedometer.distanceMeters > 0 ? pedometer.distanceMeters : RouteDataValidator.distance(of: validatedRoute)
        let metrics = GaitAnalyzer.analyze(
            stepCount: pedometer.steps,
            duration: max(activeDuration, 1),
            distance: distance,
            motion: motion.frames,
            route: location.route
        )
        latestMetrics = metrics
        terrainSegments = TerrainAnalyzer.classify(route: validatedRoute, motion: motion.frames)

        let session = WalkingSession(
            startedAt: startedAt,
            endedAt: endedAt,
            metrics: metrics,
            route: validatedRoute,
            segments: terrainSegments,
            activeDuration: activeDuration,
            pauseEvents: pauseEvents
        )
        (context ?? modelContext)?.insert(session)

        do {
            try (context ?? modelContext)?.save()
            statusMessage = "Walk saved successfully"
            state = .idle
        } catch {
            state = .error("Could not save session: \(error.localizedDescription)")
        }
        self.startedAt = nil
        modelContext = nil
        isPaused = false
    }

    func resetError() {
        if case .error = state {
            state = .idle
            statusMessage = "Ready to record"
        }
    }

    private func tick() {
        guard let startedAt, state == .recording else { return }
        let now = Date()
        evaluateMovement(at: now)
        let pendingExcluded: TimeInterval
        if activeMode == .autoFinish, let stationarySince {
            pendingExcluded = max(0, now.timeIntervalSince(stationarySince))
        } else if activeMode == .autoPause, let currentPauseStart {
            pendingExcluded = max(0, now.timeIntervalSince(currentPauseStart))
        } else {
            pendingExcluded = 0
        }
        elapsed = max(0, now.timeIntervalSince(startedAt) - accumulatedPause - pendingExcluded)
        currentStationarySeconds = stationarySince.map { max(0, now.timeIntervalSince($0)) } ?? 0
        refreshMetrics()

        if activeMode == .autoFinish,
           hasDetectedMovement,
           let stationarySince,
           now.timeIntervalSince(stationarySince) >= stationaryThreshold {
            // Stop only after movement has first been confirmed and a fresh GPS
            // stream continues to support the stillness decision. If GPS becomes
            // unavailable/stale, evaluateMovement clears the countdown instead.
            stop(context: modelContext)
        }
    }

    private func evaluateMovement(at now: Date) {
        guard activeMode != .standard else { return }
        guard let latest = location.latestLocation,
              latest.horizontalAccuracy >= 0,
              latest.horizontalAccuracy <= 35,
              let observedSpeed = observedWalkingSpeed(latest: latest) else {
            // Missing/invalid GPS is not evidence of stillness.
            if !isPaused {
                stationarySince = nil
                currentStationarySeconds = 0
            }
            return
        }

        let sampleAge = now.timeIntervalSince(latest.timestamp)
        guard sampleAge >= -2, sampleAge <= maximumStationaryGPSAge else {
            // Do not let a stale GPS fix complete the inactivity countdown.
            if !isPaused {
                stationarySince = nil
                currentStationarySeconds = 0
            }
            return
        }

        if observedSpeed > speedThreshold {
                hasDetectedMovement = true
                stationarySince = nil
                currentStationarySeconds = 0
                if isPaused { resume(at: now) }
                return
        }

        if observedSpeed <= speedThreshold, hasDetectedMovement, stationarySince == nil {
            stationarySince = latest.timestamp
        }

        // The countdown only progresses while the latest GPS fix remains fresh.
        if let stationarySince {
            let stationaryDuration = now.timeIntervalSince(stationarySince)
            currentStationarySeconds = max(0, stationaryDuration)
            if stationaryDuration >= stationaryThreshold {
                switch activeMode {
                case .standard: break
                case .autoPause:
                    if !isPaused { pause(at: stationarySince) }
                case .autoFinish: break
                }
            }
        }
    }

    private func observedWalkingSpeed(latest: CLLocation) -> Double? {
        // Prefer Core Location's speed when it is valid. Negative speed means
        // "unknown" in Core Location, not zero; derive a fallback from two
        // recent validated positions instead of treating unknown as stillness.
        if latest.speed.isFinite, latest.speed >= 0 {
            return latest.speed <= 8 ? latest.speed : nil
        }

        let valid = RouteDataValidator.validate(location.route).samples
        guard valid.count >= 2,
              let previous = valid.dropLast().last,
              let current = valid.last else { return nil }

        let interval = current.timestamp.timeIntervalSince(previous.timestamp)
        guard interval > 0, interval <= 20 else { return nil }

        let first = CLLocation(latitude: previous.latitude, longitude: previous.longitude)
        let second = CLLocation(latitude: current.latitude, longitude: current.longitude)
        let derived = first.distance(from: second) / interval
        return derived.isFinite && derived <= 8 ? derived : nil
    }

    private func pause(at date: Date) {
        guard !isPaused else { return }
        isPaused = true
        currentPauseStart = date
        currentPauseCoordinate = location.latestLocation?.coordinate ?? location.route.last?.coordinate
        statusMessage = "Paused · waiting for movement"
    }

    private func resume(at date: Date) {
        guard isPaused, let currentPauseStart else { return }
        accumulatedPause += max(0, date.timeIntervalSince(currentPauseStart))
        closePause(at: date)
        self.currentPauseStart = nil
        currentPauseCoordinate = nil
        isPaused = false
        stationarySince = nil
        currentStationarySeconds = 0
        statusMessage = "Recording resumed"
    }

    private func closePause(at date: Date) {
        guard let start = currentPauseStart else { return }
        appendPauseEvent(start: start, end: date, coordinate: currentPauseCoordinate)
    }

    private func appendPauseEvent(start: Date, end: Date,
                                  coordinate: CLLocationCoordinate2D? = nil) {
        let resolvedCoordinate = coordinate
            ?? location.latestLocation?.coordinate
            ?? location.route.last?.coordinate
        guard let resolvedCoordinate else { return }
        pauseEvents.append(PauseEvent(
            startedAt: start,
            endedAt: end,
            latitude: resolvedCoordinate.latitude,
            longitude: resolvedCoordinate.longitude
        ))
    }

    private func stopAllSensors() {
        timer?.invalidate()
        timer = nil
        motion.stop()
        location.onLocationUpdate = nil
        location.stop()
        pedometer.stop()
        altimeter.stop()
    }

    private var routeDistance: Double {
        RouteDataValidator.distance(of: location.route)
    }

    private func refreshMetrics() {
        latestMetrics = GaitAnalyzer.analyze(
            stepCount: pedometer.steps,
            duration: max(elapsed, 1),
            distance: pedometer.distanceMeters > 0 ? pedometer.distanceMeters : routeDistance,
            motion: motion.frames,
            route: location.route
        )
    }
}
