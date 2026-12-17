import Foundation
import Combine
import CoreMotion

@MainActor
final class PedometerService: ObservableObject {
    @Published private(set) var steps: Int = 0
    @Published private(set) var distanceMeters: Double = 0
    private let pedometer = CMPedometer()
    private var startDate: Date?

    var isAvailable: Bool { CMPedometer.isStepCountingAvailable() }
    func start() {
        guard isAvailable else { return }
        steps = 0; distanceMeters = 0; startDate = Date()
        pedometer.startUpdates(from: startDate!) { [weak self] data, _ in
            guard let data else { return }
            Task { @MainActor in
                self?.steps = data.numberOfSteps.intValue
                self?.distanceMeters = data.distance?.doubleValue ?? 0
            }
        }
    }
    func stop() { pedometer.stopUpdates() }
}
