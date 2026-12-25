import XCTest
@testable import GaitSense

final class GaitAnalyzerTests: XCTestCase {
    func testCadenceAndAverageStepLength() {
        let metrics = GaitAnalyzer.analyze(stepCount: 120, duration: 60, distance: 84, motion: [], route: [])
        XCTAssertEqual(metrics.cadence, 120, accuracy: 0.001)
        XCTAssertEqual(metrics.averageStepLength, 0.7, accuracy: 0.001)
    }

    func testZeroDurationDoesNotProduceInfinity() {
        let metrics = GaitAnalyzer.analyze(stepCount: 10, duration: 0, distance: 5, motion: [], route: [])
        XCTAssertEqual(metrics.cadence, 0)
        XCTAssertTrue(metrics.averageSpeed.isFinite)
    }

    func testStatisticsHandlesEmptyInput() {
        let stats = DescriptiveStatistics([])
        XCTAssertEqual(stats.count, 0)
        XCTAssertEqual(stats.mean, 0)
    }

    func testStatisticsMeanAndVariation() {
        let stats = DescriptiveStatistics([1, 2, 3])
        XCTAssertEqual(stats.mean, 2, accuracy: 0.001)
        XCTAssertGreaterThan(stats.standardDeviation, 0)
    }

    func testStatisticsMedianForEvenAndOddSamples() {
        XCTAssertEqual(DescriptiveStatistics([9, 1, 5]).median, 5, accuracy: 0.001)
        XCTAssertEqual(DescriptiveStatistics([1, 2, 8, 9]).median, 5, accuracy: 0.001)
    }

    func testRouteValidatorRejectsPoorAccuracyAndKeepsValidSamples() {
        let start = Date()
        let samples = [
            RouteSample(timestamp: start, latitude: 59.3300, longitude: 18.0600,
                        altitude: 20, horizontalAccuracy: 5, verticalAccuracy: 5, speed: 0),
            RouteSample(timestamp: start.addingTimeInterval(1), latitude: 59.3301, longitude: 18.0600,
                        altitude: 20, horizontalAccuracy: -1, verticalAccuracy: -1, speed: -1),
            RouteSample(timestamp: start.addingTimeInterval(10), latitude: 59.33005, longitude: 18.0600,
                        altitude: 20, horizontalAccuracy: 8, verticalAccuracy: 8, speed: 1)
        ]

        let result = RouteDataValidator.validate(samples)
        XCTAssertEqual(result.samples.count, 2)
        XCTAssertEqual(result.rejectedCount, 1)
        XCTAssertEqual(result.acceptedFraction, 2.0 / 3.0, accuracy: 0.001)
    }

    func testRouteValidatorRejectsImplausibleGPSJump() {
        let start = Date()
        let samples = [
            RouteSample(timestamp: start, latitude: 59.3300, longitude: 18.0600,
                        altitude: 20, horizontalAccuracy: 5, verticalAccuracy: 5, speed: 0),
            RouteSample(timestamp: start.addingTimeInterval(1), latitude: 59.3320, longitude: 18.0600,
                        altitude: 20, horizontalAccuracy: 5, verticalAccuracy: 5, speed: 2)
        ]

        let result = RouteDataValidator.validate(samples)
        XCTAssertEqual(result.samples.count, 1)
        XCTAssertEqual(result.rejectedCount, 1)
    }

    func testElevationMedianFilterSuppressesIsolatedGPSAltitudeSpike() {
        let start = Date()
        let altitudes = [50.0, 50.2, 54.0, 50.1, 50.0]
        let route = altitudes.enumerated().map { index, altitude in
            RouteSample(timestamp: start.addingTimeInterval(Double(index) * 10),
                        latitude: 59.33 + Double(index) * 0.00001,
                        longitude: 18.06,
                        altitude: altitude,
                        horizontalAccuracy: 5,
                        verticalAccuracy: 5,
                        speed: 0.2)
        }

        let result = RouteElevationAnalysis.gainAndLoss(from: route)
        XCTAssertLessThan(result.gain, 2.0)
        XCTAssertLessThan(result.loss, 2.0)
    }

    func testRelativeElevationProfileStartsAtZero() {
        let start = Date()
        let route = (0..<5).map { index in
            RouteSample(timestamp: start.addingTimeInterval(Double(index) * 10),
                        latitude: 59.33 + Double(index) * 0.00001,
                        longitude: 18.06,
                        altitude: 40.0 + Double(index),
                        horizontalAccuracy: 5,
                        verticalAccuracy: 5,
                        speed: 0.2)
        }

        let profile = RouteElevationAnalysis.profile(from: route)
        XCTAssertEqual(profile.first?.relativeAltitude ?? -999, 0, accuracy: 0.001)
        XCTAssertEqual(profile.count, 5)
    }

    func testTerrainSegmentsIncludeMotionDerivedMetricsWhenEventsExist() {
        let start = Date()
        let route = (0..<5).map { index in
            RouteSample(timestamp: start.addingTimeInterval(Double(index) * 10),
                        latitude: 59.33 + Double(index) * 0.0001,
                        longitude: 18.06,
                        altitude: Double(index) * 1.2,
                        horizontalAccuracy: 5,
                        verticalAccuracy: 5,
                        speed: 1.0)
        }
        let motion = (0..<401).map { index -> MotionFrame in
            let peak = index % 10 == 5
            return MotionFrame(timestamp: start.addingTimeInterval(Double(index) / 10),
                               accelerationX: 0, accelerationY: 0, accelerationZ: 0,
                               rotationX: 0, rotationY: 0, rotationZ: 0,
                               userAccelerationMagnitude: peak ? 0.5 : 0.01)
        }

        let segments = TerrainAnalyzer.classify(route: route, motion: motion)
        XCTAssertFalse(segments.isEmpty)
        XCTAssertGreaterThan(segments[0].cadence, 0)
        XCTAssertGreaterThanOrEqual(segments[0].stepIntervalCV, 0)
    }

}
