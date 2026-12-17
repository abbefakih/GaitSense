import Foundation
import CoreLocation
import SwiftData

struct MotionFrame: Codable, Identifiable, Sendable {
    var id = UUID()
    let timestamp: Date
    let accelerationX: Double
    let accelerationY: Double
    let accelerationZ: Double
    let rotationX: Double
    let rotationY: Double
    let rotationZ: Double
    let userAccelerationMagnitude: Double
}

struct RouteSample: Codable, Identifiable, Sendable {
    var id = UUID()
    let timestamp: Date
    let latitude: Double
    let longitude: Double
    let altitude: Double
    let horizontalAccuracy: Double
    let verticalAccuracy: Double
    let speed: Double

    var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }
}

struct PauseEvent: Codable, Identifiable, Sendable {
    var id = UUID()
    let startedAt: Date
    let endedAt: Date
    let latitude: Double
    let longitude: Double

    var durationSeconds: TimeInterval { max(0, endedAt.timeIntervalSince(startedAt)) }
    var coordinate: CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }
}

struct GaitMetrics: Codable, Sendable {
    var stepCount: Int = 0
    var cadence: Double = 0
    var averageSpeed: Double = 0
    var distanceMeters: Double = 0
    var averageStepLength: Double = 0
    var stepIntervalCV: Double = 0
    var elevationGain: Double = 0
    var elevationLoss: Double = 0
    var averageGradePercent: Double = 0
    var validGPSFraction: Double = 0
    var dataQuality: String = "Awaiting data"
}

struct TerrainSegment: Identifiable, Codable, Sendable {
    var id = UUID()
    let startDate: Date
    let endDate: Date
    let classification: TerrainType
    let distanceMeters: Double
    let meanGradePercent: Double
    let meanSpeed: Double
    let cadence: Double
    let stepIntervalCV: Double
}

enum TerrainType: String, Codable, CaseIterable, Sendable {
    case flat = "Flat"
    case uphill = "Uphill"
    case downhill = "Downhill"
    case unknown = "Unknown"
}

@Model
final class WalkingSession {
    var id: UUID
    var startedAt: Date
    var endedAt: Date
    var durationSeconds: Double
    var distanceMeters: Double
    var stepCount: Int
    var cadence: Double
    var averageSpeed: Double
    var averageStepLength: Double
    var stepIntervalCV: Double
    var elevationGain: Double
    var elevationLoss: Double
    var averageGradePercent: Double
    var dataQuality: String
    var routeData: Data
    var terrainData: Data
    var pauseEventsData: Data = Data()

    init(startedAt: Date, endedAt: Date, metrics: GaitMetrics, route: [RouteSample],
         segments: [TerrainSegment], activeDuration: TimeInterval? = nil,
         pauseEvents: [PauseEvent] = []) {
        self.id = UUID()
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.durationSeconds = max(0, activeDuration ?? endedAt.timeIntervalSince(startedAt))
        self.distanceMeters = metrics.distanceMeters
        self.stepCount = metrics.stepCount
        self.cadence = metrics.cadence
        self.averageSpeed = metrics.averageSpeed
        self.averageStepLength = metrics.averageStepLength
        self.stepIntervalCV = metrics.stepIntervalCV
        self.elevationGain = metrics.elevationGain
        self.elevationLoss = metrics.elevationLoss
        self.averageGradePercent = metrics.averageGradePercent
        self.dataQuality = metrics.dataQuality
        self.routeData = (try? JSONEncoder().encode(route)) ?? Data()
        self.terrainData = (try? JSONEncoder().encode(segments)) ?? Data()
        self.pauseEventsData = (try? JSONEncoder().encode(pauseEvents)) ?? Data()
    }

    var route: [RouteSample] { (try? JSONDecoder().decode([RouteSample].self, from: routeData)) ?? [] }
    var terrainSegments: [TerrainSegment] { (try? JSONDecoder().decode([TerrainSegment].self, from: terrainData)) ?? [] }
    var pauseEvents: [PauseEvent] { (try? JSONDecoder().decode([PauseEvent].self, from: pauseEventsData)) ?? [] }
}
