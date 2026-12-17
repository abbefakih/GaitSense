
import Foundation

struct DescriptiveStatistics {
    let count: Int
    let mean: Double
    let standardDeviation: Double
    let coefficientOfVariation: Double
    let median: Double

    init(_ values: [Double]) {
        let cleanValues = values.filter { $0.isFinite }
        let sampleCount = cleanValues.count

        count = sampleCount

        guard sampleCount > 0 else {
            mean = 0
            standardDeviation = 0
            coefficientOfVariation = 0
            median = 0
            return
        }

        // Calculate mean using a local value.
        let calculatedMean =
            cleanValues.reduce(0, +) / Double(sampleCount)

        // Calculate population variance.
        let variance = cleanValues.reduce(0.0) {
            partialResult, value in
            partialResult + pow(value - calculatedMean, 2)
        } / Double(sampleCount)

        let calculatedStandardDeviation = sqrt(variance)

        mean = calculatedMean
        standardDeviation = calculatedStandardDeviation
        let sortedValues = cleanValues.sorted()
        if sampleCount.isMultiple(of: 2) {
            median = (sortedValues[sampleCount / 2 - 1] + sortedValues[sampleCount / 2]) / 2
        } else {
            median = sortedValues[sampleCount / 2]
        }

        coefficientOfVariation = calculatedMean == 0
            ? 0
            : calculatedStandardDeviation / abs(calculatedMean) * 100
    }
}

