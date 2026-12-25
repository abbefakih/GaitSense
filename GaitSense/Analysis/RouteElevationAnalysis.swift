import Foundation

/// Shared, conservative GPS-altitude processing for profiles, gain/loss and terrain.
/// Values are estimates; this filter reduces isolated spikes but cannot replace a surveyed reference.
struct ElevationPoint: Identifiable {
    let id: Int
    let timestamp: Date
    let altitude: Double
    let relativeAltitude: Double
    let verticalAccuracy: Double
}

enum RouteElevationAnalysis {
    static let maximumVerticalAccuracy = 25.0
    static let deadbandMeters = 2.0

    static func profile(from route: [RouteSample], windowSize: Int = 5) -> [ElevationPoint] {
        let usable = route
            .filter {
                $0.altitude.isFinite &&
                $0.verticalAccuracy.isFinite &&
                $0.verticalAccuracy > 0 &&
                $0.verticalAccuracy <= maximumVerticalAccuracy
            }
            .sorted { $0.timestamp < $1.timestamp }

        guard usable.count >= 3 else { return [] }
        let window = max(3, windowSize)
        let smoothed = usable.indices.map { index -> Double in
            let lower = max(0, index - window / 2)
            let upper = min(usable.count - 1, index + window / 2)
            return median(Array(usable[lower...upper]).map(\.altitude))
        }
        guard let baseline = smoothed.first else { return [] }

        return usable.indices.map { index in
            ElevationPoint(
                id: index,
                timestamp: usable[index].timestamp,
                altitude: smoothed[index],
                relativeAltitude: smoothed[index] - baseline,
                verticalAccuracy: usable[index].verticalAccuracy
            )
        }
    }

    /// Hysteresis accumulates a climb/descent only after the smoothed profile
    /// moves at least the deadband from the last confirmed reference level.
    static func gainAndLoss(from route: [RouteSample]) -> (gain: Double, loss: Double) {
        let points = profile(from: route)
        guard let first = points.first else { return (0, 0) }

        var anchor = first.altitude
        var gain = 0.0
        var loss = 0.0

        for point in points.dropFirst() {
            let delta = point.altitude - anchor
            if delta >= deadbandMeters {
                gain += delta
                anchor = point.altitude
            } else if delta <= -deadbandMeters {
                loss += abs(delta)
                anchor = point.altitude
            }
        }
        return (gain, loss)
    }

    static func median(_ values: [Double]) -> Double {
        let sorted = values.filter(\.isFinite).sorted()
        guard !sorted.isEmpty else { return 0 }
        let middle = sorted.count / 2
        if sorted.count.isMultiple(of: 2) {
            return (sorted[middle - 1] + sorted[middle]) / 2
        }
        return sorted[middle]
    }
}
