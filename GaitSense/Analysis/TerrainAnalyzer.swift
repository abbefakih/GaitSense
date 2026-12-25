import Foundation
import CoreLocation

struct TerrainAnalyzer {
    /// Classifies route windows only when horizontal and vertical measurements are usable.
    /// Missing altitude remains unavailable; it is never silently classified as flat.
    static func classify(route: [RouteSample], motion: [MotionFrame] = [], windowSize: Int = 5) -> [TerrainSegment] {
        let cleanRoute = RouteDataValidator.validate(route).samples
        guard cleanRoute.count >= 3 else { return [] }

        let window = max(3, windowSize)
        var segments: [TerrainSegment] = []

        for start in stride(from: 0, to: cleanRoute.count - 2, by: window - 1) {
            let end = min(cleanRoute.count - 1, start + window - 1)
            let slice = Array(cleanRoute[start...end])
            guard slice.count >= 3,
                  let first = slice.first,
                  let last = slice.last,
                  slice.allSatisfy({
                      $0.verticalAccuracy.isFinite &&
                      $0.verticalAccuracy > 0 &&
                      $0.verticalAccuracy <= RouteElevationAnalysis.maximumVerticalAccuracy
                  }) else { continue }

            let pathDistance = zip(slice, slice.dropFirst()).reduce(0.0) { total, pair in
                let a = CLLocation(latitude: pair.0.latitude, longitude: pair.0.longitude)
                let b = CLLocation(latitude: pair.1.latitude, longitude: pair.1.longitude)
                return total + a.distance(from: b)
            }
            guard pathDistance >= 8 else { continue }

            let elevationProfile = RouteElevationAnalysis.profile(from: slice)
            guard let firstElevation = elevationProfile.first,
                  let lastElevation = elevationProfile.last else { continue }
            let grade = (lastElevation.altitude - firstElevation.altitude) / pathDistance * 100
            guard grade.isFinite, abs(grade) <= 25 else { continue }

            let classification: TerrainType
            if grade >= 3 { classification = .uphill }
            else if grade <= -3 { classification = .downhill }
            else { classification = .flat }

            let speeds = slice.map(\.speed).filter { $0.isFinite && $0 >= 0 && $0 <= 8 }
            let meanSpeed = speeds.isEmpty ? 0 : speeds.reduce(0, +) / Double(speeds.count)

            // Associate motion-derived candidate events with this route window.
            // These are exploratory phone-motion events, not verified foot strikes.
            let segmentEvents = candidateEvents(from: motion, between: first.timestamp, and: last.timestamp)
            let intervals = zip(segmentEvents, segmentEvents.dropFirst())
                .map { $1.timeIntervalSince($0) }
                .filter { $0.isFinite && $0 >= 0.30 && $0 <= 2.0 }
            let meanInterval = intervals.isEmpty ? 0 : intervals.reduce(0, +) / Double(intervals.count)
            let cadence = meanInterval > 0 ? 60.0 / meanInterval : 0
            let intervalCV: Double
            if intervals.count >= 4 {
                let mean = meanInterval
                let variance = intervals.reduce(0.0) { $0 + pow($1 - mean, 2) } / Double(intervals.count)
                intervalCV = mean > 0 ? sqrt(variance) / mean * 100 : 0
            } else {
                intervalCV = 0
            }

            segments.append(TerrainSegment(
                startDate: first.timestamp,
                endDate: last.timestamp,
                classification: classification,
                distanceMeters: pathDistance,
                meanGradePercent: grade,
                meanSpeed: meanSpeed,
                cadence: cadence,
                stepIntervalCV: intervalCV
            ))
        }

        return segments
    }

    private static func candidateEvents(from motion: [MotionFrame], between start: Date, and end: Date) -> [Date] {
        let frames = motion.filter { $0.timestamp >= start && $0.timestamp <= end }
            .sorted { $0.timestamp < $1.timestamp }
        guard frames.count >= 3 else { return [] }
        let values = frames.map(\.userAccelerationMagnitude)
        let smoothed = values.indices.map { index -> Double in
            let lower = max(0, index - 2)
            let upper = min(values.count - 1, index + 2)
            return values[lower...upper].reduce(0, +) / Double(upper - lower + 1)
        }
        var events: [Date] = []
        for index in 1..<(smoothed.count - 1) {
            guard smoothed[index].isFinite, smoothed[index] > 0.13,
                  smoothed[index] > smoothed[index - 1], smoothed[index] >= smoothed[index + 1] else { continue }
            let timestamp = frames[index].timestamp
            if let last = events.last, timestamp.timeIntervalSince(last) < 0.28 { continue }
            events.append(timestamp)
        }
        return events
    }
}
