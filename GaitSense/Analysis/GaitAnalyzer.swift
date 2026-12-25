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

        let elevation = RouteElevationAnalysis.gainAndLoss(from: validRoute)
        let gain = elevation.gain
        let loss = elevation.loss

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
        let median = RouteElevationAnalysis.median(sorted)
        let deviations = sorted.map { abs($0 - median) }.sorted()
        let mad = RouteElevationAnalysis.median(deviations)
        guard mad > 0 else { return clean }

        let robustSpread = 1.4826 * mad
        let lower = max(0.30, median - 3.0 * robustSpread)
        let upper = min(2.0, median + 3.0 * robustSpread)
        return clean.filter { $0 >= lower && $0 <= upper }
    }

    private static func grade(route: [RouteSample]) -> Double {
        let usableRoute = route.filter {
            $0.verticalAccuracy.isFinite &&
            $0.verticalAccuracy > 0 &&
            $0.verticalAccuracy <= RouteElevationAnalysis.maximumVerticalAccuracy
        }.sorted { $0.timestamp < $1.timestamp }
        let profile = RouteElevationAnalysis.profile(from: usableRoute)
        guard profile.count > 1, profile.count == usableRoute.count else { return 0 }

        var grades: [Double] = []
        for index in 0..<(profile.count - 1) {
            let first = usableRoute[index]
            let second = usableRoute[index + 1]
            let a = CLLocation(latitude: first.latitude, longitude: first.longitude)
            let b = CLLocation(latitude: second.latitude, longitude: second.longitude)
            let horizontal = a.distance(from: b)
            let vertical = profile[index + 1].altitude - profile[index].altitude

            guard horizontal >= 3, horizontal <= 30, vertical.isFinite else { continue }
            let grade = vertical / horizontal * 100
            if grade.isFinite && abs(grade) <= 25 { grades.append(grade) }
        }

        guard !grades.isEmpty else { return 0 }
        return RouteElevationAnalysis.median(grades)
    }
}
