import Foundation
import CoreLocation

struct GaitAnalyzer {
    static func analyze(
        stepCount: Int,
        duration: TimeInterval,
        distance: Double,
        motion: [MotionFrame],
        route: [RouteSample]
    ) -> GaitMetrics {
        let safeDuration = duration.isFinite ? max(duration, 0) : 0
        let safeDistance = distance.isFinite ? max(distance, 0) : 0
        let minutes = safeDuration / 60
        let safeSteps = max(0, stepCount)
        let cadence = minutes > 0 ? Double(safeSteps) / minutes : 0

        let intervals = detectStepIntervals(motion: motion)
        let robustIntervals = rejectIntervalOutliers(intervals)
        let intervalStats = DescriptiveStatistics(robustIntervals)
        let cv = intervalStats.count >= 4 ? intervalStats.coefficientOfVariation : 0

        let routeValidation = RouteDataValidator.validate(route)
        let validRoute = routeValidation.samples
        let fraction = routeValidation.acceptedFraction

        let altitudeSamples = validRoute.filter {
            $0.verticalAccuracy.isFinite &&
            $0.verticalAccuracy > 0 &&
            $0.verticalAccuracy <= 50
        }
        var gain = 0.0
        var loss = 0.0
        if altitudeSamples.count > 1 {
            for pair in zip(altitudeSamples, altitudeSamples.dropFirst()) {
                let delta = pair.1.altitude - pair.0.altitude
                // Ignore small altitude fluctuations likely caused by sensor noise.
                if abs(delta) >= 1.5 {
                    if delta > 0 { gain += delta } else { loss += abs(delta) }
                }
            }
        }

        let speed = safeDuration > 0 ? safeDistance / safeDuration : 0
        let stepLength = safeSteps > 0 ? safeDistance / Double(safeSteps) : 0
        let quality: String
        if route.isEmpty {
            quality = "No GPS route"
        } else if validRoute.count < 2 {
            quality = "Insufficient valid GPS samples"
        } else if fraction >= 0.85 {
            quality = "Good GPS coverage"
        } else if fraction >= 0.60 {
            quality = "Moderate GPS quality"
        } else {
            quality = "Limited GPS quality"
        }

        return GaitMetrics(
            stepCount: safeSteps,
            cadence: cadence,
            averageSpeed: speed,
            distanceMeters: safeDistance,
            averageStepLength: stepLength,
            stepIntervalCV: cv,
            elevationGain: gain,
            elevationLoss: loss,
            averageGradePercent: grade(route: validRoute),
            validGPSFraction: fraction,
            dataQuality: quality
        )
    }

    // Acceleration peaks are candidate steps, not validated foot contacts.
    static func detectStepIntervals(
        motion: [MotionFrame],
        threshold: Double = 0.13,
        refractory: TimeInterval = 0.28
    ) -> [Double] {
        guard motion.count >= 3 else { return [] }
        let ordered = motion.sorted { $0.timestamp < $1.timestamp }
        let values = ordered.map(\.userAccelerationMagnitude)
        let smoothed = values.indices.map { index -> Double in
            let lower = max(0, index - 2)
            let upper = min(values.count - 1, index + 2)
            return values[lower...upper].reduce(0, +) / Double(upper - lower + 1)
        }

        var peaks: [Date] = []
        for index in 1..<(smoothed.count - 1) {
            guard smoothed[index].isFinite,
                  smoothed[index] > threshold,
                  smoothed[index] > smoothed[index - 1],
                  smoothed[index] >= smoothed[index + 1] else { continue }

            let timestamp = ordered[index].timestamp
            if let last = peaks.last,
               timestamp.timeIntervalSince(last) < refractory { continue }
            peaks.append(timestamp)
        }

        return zip(peaks, peaks.dropFirst())
            .map { $1.timeIntervalSince($0) }
            .filter { $0.isFinite && $0 >= 0.30 && $0 <= 2.0 }
    }

    private static func rejectIntervalOutliers(_ values: [Double]) -> [Double] {
        let clean = values.filter { $0.isFinite && $0 >= 0.30 && $0 <= 2.0 }
        guard clean.count >= 5 else { return clean }

        let sorted = clean.sorted()
        let median = sorted[sorted.count / 2]
        let deviations = sorted.map { abs($0 - median) }.sorted()
        let mad = deviations[deviations.count / 2]
        guard mad > 0 else { return clean }

        let robustSpread = 1.4826 * mad
        let lower = max(0.30, median - 3.0 * robustSpread)
        let upper = min(2.0, median + 3.0 * robustSpread)
        return clean.filter { $0 >= lower && $0 <= upper }
    }

    private static func grade(route: [RouteSample]) -> Double {
        guard route.count > 1 else { return 0 }
        var grades: [Double] = []

        for (first, second) in zip(route, route.dropFirst()) {
            guard first.verticalAccuracy > 0, first.verticalAccuracy <= 50,
                  second.verticalAccuracy > 0, second.verticalAccuracy <= 50 else { continue }

            let a = CLLocation(latitude: first.latitude, longitude: first.longitude)
            let b = CLLocation(latitude: second.latitude, longitude: second.longitude)
            let horizontal = a.distance(from: b)
            let vertical = second.altitude - first.altitude

            guard horizontal >= 3, horizontal <= 30, vertical.isFinite else { continue }
            let grade = vertical / horizontal * 100
            // Exclude extreme single-segment values that are almost certainly GPS altitude noise.
            if grade.isFinite && abs(grade) <= 25 { grades.append(grade) }
        }

        guard !grades.isEmpty else { return 0 }
        return DescriptiveStatistics(grades).median
    }
}
