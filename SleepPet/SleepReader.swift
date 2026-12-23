import Foundation
import HealthKit

/// Reads sleep from Apple Health. The app never writes to Health.
struct SleepReader {
    private let store = HKHealthStore()
    private let sleepType = HKCategoryType(.sleepAnalysis)

    func requestAccess() async throws {
        try await store.requestAuthorization(toShare: [], read: [sleepType])
    }

    /// The watch only keeps recent Health data, which is why the pet saves its own nights.
    func recentSegments() async throws -> [SleepSegment] {
        let weekAgo = Date.now.addingTimeInterval(-8 * 24 * 3600)
        let start = max(weekAgo, store.earliestPermittedSampleDate())
        let range = HKQuery.predicateForSamples(withStart: start, end: nil)
        let query = HKSampleQueryDescriptor(
            predicates: [.categorySample(type: sleepType, predicate: range)],
            sortDescriptors: [SortDescriptor(\.startDate)]
        )
        return try await query.result(for: store).compactMap { sample in
            guard let kind = Self.kind(of: sample) else { return nil }
            return SleepSegment(kind: kind, start: sample.startDate, end: sample.endDate)
        }
    }

    private static func kind(of sample: HKCategorySample) -> SleepSegment.Kind? {
        switch HKCategoryValueSleepAnalysis(rawValue: sample.value) {
        case .asleepDeep: return .deep
        case .asleepREM: return .rem
        case .asleepCore: return .light
        case .asleepUnspecified: return .unspecified
        default: return nil // awake or just in bed
        }
    }
}
