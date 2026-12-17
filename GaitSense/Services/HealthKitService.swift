import Foundation
import Combine
import HealthKit

struct HealthMetric: Identifiable, Sendable {
    let id: String
    let title: String
    let value: Double
    let unit: String
    let date: Date
}

@MainActor
final class HealthKitService: ObservableObject {
    @Published private(set) var metrics: [HealthMetric] = []
    @Published private(set) var isAvailable = HKHealthStore.isHealthDataAvailable()
    @Published private(set) var isLoading = false
    @Published private(set) var statusMessage = "Health data has not been requested."

    private let store = HKHealthStore()

    private var types: [(HKQuantityTypeIdentifier, HKUnit, String, String)] {
        [
            (.walkingSpeed, .meter().unitDivided(by: .second()), "Walking speed", "m/s"),
            (.walkingStepLength, .meter(), "Step length", "m"),
            (.walkingAsymmetryPercentage, .percent(), "Walking asymmetry", "%"),
            (.walkingDoubleSupportPercentage, .percent(), "Double support", "%")
        ]
    }

    func requestAccess() async {
        guard isAvailable else {
            statusMessage = "HealthKit is unavailable on this device."
            return
        }
        isLoading = true
        defer { isLoading = false }

        let readTypes = Set(types.compactMap { HKObjectType.quantityType(forIdentifier: $0.0) })
        do {
            try await store.requestAuthorization(toShare: [], read: readTypes)
            statusMessage = "Permission request completed. HealthKit does not reveal whether read access was denied; no samples may simply mean no data is available."
            await refreshRecentMetrics()
        } catch {
            statusMessage = "Health access failed: \(error.localizedDescription)"
        }
    }

    func refreshRecentMetrics() async {
        guard isAvailable else { return }
        isLoading = true
        defer { isLoading = false }

        let startDate = Calendar.current.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: Date(), options: .strictStartDate)
        let descriptor = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        var collected: [HealthMetric] = []

        for (identifier, unit, title, unitLabel) in types {
            guard let type = HKObjectType.quantityType(forIdentifier: identifier) else { continue }
            do {
                let samples: [HKQuantitySample] = try await withCheckedThrowingContinuation { continuation in
                    let query = HKSampleQuery(
                        sampleType: type,
                        predicate: predicate,
                        limit: 30,
                        sortDescriptors: [descriptor]
                    ) { _, results, error in
                        if let error {
                            continuation.resume(throwing: error)
                        } else {
                            continuation.resume(returning: results as? [HKQuantitySample] ?? [])
                        }
                    }
                    store.execute(query)
                }

                collected.append(contentsOf: samples.map { sample in
                    HealthMetric(
                        id: "\(identifier.rawValue)-\(sample.uuid.uuidString)",
                        title: title,
                        value: sample.quantity.doubleValue(for: unit),
                        unit: unitLabel,
                        date: sample.endDate
                    )
                })
            } catch {
                statusMessage = "Could not read \(title): \(error.localizedDescription)"
            }
        }

        metrics = collected.sorted { $0.date > $1.date }
        if metrics.isEmpty {
            statusMessage = "No supported walking samples were found in the last 30 days. This does not confirm whether access was denied."
        } else {
            statusMessage = "Loaded \(metrics.count) HealthKit samples from the last 30 days."
        }
    }
}
