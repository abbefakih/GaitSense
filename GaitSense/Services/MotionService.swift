import Foundation
import Combine
import CoreMotion

@MainActor
final class MotionService: ObservableObject {
    @Published private(set) var isAvailable = false
    @Published private(set) var sampleCount = 0

    private let manager = CMMotionManager()
    private(set) var frames: [MotionFrame] = []
    private var lastStoredTimestamp: TimeInterval = 0
    private let storageInterval: TimeInterval = 0.10 // Store 10 Hz from a 50 Hz sensor stream.
    private let maximumStoredFrames = 30_000

    init() { isAvailable = manager.isDeviceMotionAvailable }

    func start() throws {
        guard manager.isDeviceMotionAvailable else { throw SensorServiceError.motionUnavailable }
        stop()
        frames.removeAll(keepingCapacity: true)
        sampleCount = 0
        lastStoredTimestamp = 0
        manager.deviceMotionUpdateInterval = 1.0 / 50.0

        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, error in
            guard let self else { return }
            guard let motion else {
                if let error { print("GaitSense motion error: \(error.localizedDescription)") }
                return
            }
            let timestamp = motion.timestamp
            let acceleration = motion.userAcceleration
            let rotation = motion.rotationRate
            let magnitude = sqrt(
                acceleration.x * acceleration.x +
                acceleration.y * acceleration.y +
                acceleration.z * acceleration.z
            )

            Task { @MainActor in
                guard timestamp - self.lastStoredTimestamp >= self.storageInterval,
                      self.frames.count < self.maximumStoredFrames else { return }
                self.lastStoredTimestamp = timestamp
                self.frames.append(MotionFrame(
                    timestamp: Date(),
                    accelerationX: acceleration.x,
                    accelerationY: acceleration.y,
                    accelerationZ: acceleration.z,
                    rotationX: rotation.x,
                    rotationY: rotation.y,
                    rotationZ: rotation.z,
                    userAccelerationMagnitude: magnitude
                ))
                self.sampleCount = self.frames.count
            }
        }
    }

    func stop() {
        if manager.isDeviceMotionActive { manager.stopDeviceMotionUpdates() }
    }
}

enum SensorServiceError: LocalizedError {
    case motionUnavailable

    var errorDescription: String? {
        switch self {
        case .motionUnavailable:
            return "Motion sensors are unavailable on this device."
        }
    }
}
