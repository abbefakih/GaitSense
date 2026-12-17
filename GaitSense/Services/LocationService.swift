import Foundation
import Combine
import CoreLocation

@MainActor
final class LocationService: NSObject, ObservableObject, CLLocationManagerDelegate {
    @Published private(set) var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published private(set) var latestLocation: CLLocation?
    @Published private(set) var route: [RouteSample] = []
    @Published private(set) var isRecording = false
    @Published private(set) var lastError: String?
    var onLocationUpdate: ((CLLocation) -> Void)?

    private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        manager.distanceFilter = kCLDistanceFilterNone
        manager.activityType = .fitness
        manager.pausesLocationUpdatesAutomatically = false
        manager.showsBackgroundLocationIndicator = true
        authorizationStatus = manager.authorizationStatus
        updateBackgroundCapability()
    }

    /// First request foreground permission. iOS does not offer "Always" in the
    /// initial When-In-Use prompt; it is requested separately after that grant.
    func requestPermission() {
        manager.requestWhenInUseAuthorization()
    }

    func requestAlwaysPermission() {
        authorizationStatus = manager.authorizationStatus
        switch authorizationStatus {
        case .authorizedWhenInUse:
            manager.requestAlwaysAuthorization()
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways:
            lastError = nil
        case .denied, .restricted:
            lastError = "Location access is restricted. Open iPhone Settings → Privacy & Security → Location Services → GaitSense."
        @unknown default:
            lastError = "The current location permission could not be determined."
        }
    }

    func startIfAuthorized() -> Bool {
        authorizationStatus = manager.authorizationStatus
        guard authorizationStatus == .authorizedAlways || authorizationStatus == .authorizedWhenInUse else {
            lastError = "Location permission is not enabled. The walk can still be recorded without a GPS route."
            return false
        }
        route.removeAll(keepingCapacity: true)
        latestLocation = nil
        lastError = nil
        isRecording = true
        updateBackgroundCapability()
        manager.startUpdatingLocation()
        return true
    }

    func stop() {
        isRecording = false
        manager.stopUpdatingLocation()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        authorizationStatus = manager.authorizationStatus
        updateBackgroundCapability()
        if authorizationStatus == .denied || authorizationStatus == .restricted {
            lastError = "Location access is unavailable. You can still record steps and motion without a route."
        } else {
            lastError = nil
        }
    }

    private func updateBackgroundCapability() {
        // UIBackgroundModes=location is declared in Info.plist. Always access
        // allowsBackgroundLocationUpdates only when the user has granted Always.
        manager.allowsBackgroundLocationUpdates = (manager.authorizationStatus == .authorizedAlways)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard isRecording else { return }
        for location in locations {
            guard location.horizontalAccuracy >= 0,
                  location.horizontalAccuracy <= 35,
                  abs(location.timestamp.timeIntervalSinceNow) < 15 else { continue }
            if let last = route.last, location.timestamp <= last.timestamp { continue }

            latestLocation = location
            route.append(RouteSample(
                timestamp: location.timestamp,
                latitude: location.coordinate.latitude,
                longitude: location.coordinate.longitude,
                altitude: location.altitude,
                horizontalAccuracy: location.horizontalAccuracy,
                verticalAccuracy: location.verticalAccuracy,
                speed: location.speed
            ))
            onLocationUpdate?(location)
        }
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        lastError = "GPS: \(error.localizedDescription)"
    }
}
