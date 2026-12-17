import Foundation

enum TrackingMode: String, CaseIterable, Identifiable {
    case standard = "standard"
    case autoPause = "autoPause"
    case autoFinish = "autoFinish"

    var id: String { rawValue }
    var title: String {
        switch self {
        case .standard: return "Standard"
        case .autoPause: return "Auto-pause"
        case .autoFinish: return "Auto-finish"
        }
    }
    var subtitle: String {
        switch self {
        case .standard: return "The timer runs continuously. You finish the walk manually."
        case .autoPause: return "After inactivity, the walk pauses. Active time excludes pauses and recording resumes automatically."
        case .autoFinish: return "Automatically saves the walk after the selected period of confirmed stillness."
        }
    }
    var symbol: String {
        switch self {
        case .standard: return "figure.walk"
        case .autoPause: return "pause.circle"
        case .autoFinish: return "stop.circle"
        }
    }
}

enum TrackingPreferences {
    static let modeKey = "gaitsense.tracking.mode"
    static let stationarySecondsKey = "gaitsense.tracking.stationarySeconds"
    static let speedThresholdKey = "gaitsense.tracking.speedThreshold"

    static var mode: TrackingMode {
        TrackingMode(rawValue: UserDefaults.standard.string(forKey: modeKey) ?? "") ?? .autoFinish
    }
    static var stationarySeconds: TimeInterval {
        let value = UserDefaults.standard.double(forKey: stationarySecondsKey)
        return value >= 10 && value <= 60 ? value : 30
    }
    static var speedThreshold: Double {
        let value = UserDefaults.standard.double(forKey: speedThresholdKey)
        return (0.1...0.6).contains(value) ? value : 0.5
    }
}
