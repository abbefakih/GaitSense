import Foundation
import CoreLocation

struct RouteValidationResult {
    let samples: [RouteSample]
    let rejectedCount: Int
    let originalCount: Int

    var acceptedFraction: Double {
        originalCount == 0 ? 0 : Double(samples.count) / Double(originalCount)
    }
}

enum RouteDataValidator {
    static func validate(
        _ input: [RouteSample],
        maximumHorizontalAccuracy: Double = 35,
        maximumPlausibleSpeed: Double = 8.0
    ) -> RouteValidationResult {
        var accepted: [RouteSample] = []
        var rejected = 0

        for sample in input {
            let coordinateIsValid =
                sample.latitude.isFinite && sample.longitude.isFinite &&
                (-90...90).contains(sample.latitude) &&
                (-180...180).contains(sample.longitude)
            let accuracyIsValid =
                sample.horizontalAccuracy.isFinite &&
                sample.horizontalAccuracy >= 0 &&
                sample.horizontalAccuracy <= maximumHorizontalAccuracy
            let altitudeIsFinite = sample.altitude.isFinite

            guard coordinateIsValid, accuracyIsValid, altitudeIsFinite else {
                rejected += 1
                continue
            }

            if let previous = accepted.last {
                let elapsed = sample.timestamp.timeIntervalSince(previous.timestamp)
                guard elapsed > 0 else {
                    rejected += 1
                    continue
                }

                let a = CLLocation(latitude: previous.latitude, longitude: previous.longitude)
                let b = CLLocation(latitude: sample.latitude, longitude: sample.longitude)
                let impliedSpeed = a.distance(from: b) / elapsed
                let reportedSpeedIsImplausible =
                    sample.speed.isFinite && sample.speed >= 0 &&
                    sample.speed > maximumPlausibleSpeed

                guard impliedSpeed.isFinite,
                      impliedSpeed <= maximumPlausibleSpeed,
                      !reportedSpeedIsImplausible else {
                    rejected += 1
                    continue
                }
            } else if sample.speed.isFinite && sample.speed >= 0 &&
                        sample.speed > maximumPlausibleSpeed {
                rejected += 1
                continue
            }

            accepted.append(sample)
        }

        return RouteValidationResult(
            samples: accepted,
            rejectedCount: rejected,
            originalCount: input.count
        )
    }

    static func distance(of samples: [RouteSample]) -> Double {
        let clean = validate(samples).samples
        return zip(clean, clean.dropFirst()).reduce(0.0) { total, pair in
            let first = CLLocation(latitude: pair.0.latitude, longitude: pair.0.longitude)
            let second = CLLocation(latitude: pair.1.latitude, longitude: pair.1.longitude)
            return total + first.distance(from: second)
        }
    }
}
