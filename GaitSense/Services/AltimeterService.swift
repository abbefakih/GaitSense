import Foundation
import Combine
import CoreMotion

@MainActor
final class AltimeterService: ObservableObject {
    @Published private(set) var relativeAltitude: Double = 0
    @Published private(set) var pressureHPa: Double?
    private let altimeter = CMAltimeter()
    var isAvailable: Bool { CMAltimeter.isRelativeAltitudeAvailable() }
    func start() {
        guard isAvailable else { return }
        altimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] data, _ in
            guard let data else { return }
            Task { @MainActor in
                self?.relativeAltitude = data.relativeAltitude.doubleValue
                self?.pressureHPa = data.pressure.doubleValue * 10
            }
        }
    }
    func stop() { altimeter.stopRelativeAltitudeUpdates() }
}
