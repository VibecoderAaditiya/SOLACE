import HealthKit

/// Reads heart rate, steps and active calories. Never writes.
@MainActor
final class HealthStore: ObservableObject {
    @Published private(set) var vitals = Vitals()
    private let store = HKHealthStore()
    private let types: Set<HKQuantityType> = [
        HKQuantityType(.heartRate), HKQuantityType(.restingHeartRate),
        HKQuantityType(.stepCount), HKQuantityType(.activeEnergyBurned)
    ]

    var available: Bool { HKHealthStore.isHealthDataAvailable() }

    /// iOS only shows the permission sheet the first time.
    func connect() async {
        guard available else { return }
        do {
            try await store.requestAuthorization(toShare: [], read: types)
            await refresh()
        } catch {
            print("Health access failed: \(error)")
        }
    }

    func refresh() async {
        guard available else { return }
        let bpm = HKUnit.count().unitDivided(by: .minute())
        vitals = Vitals(
            heart: await latest(.heartRate, unit: bpm),
            restingHeart: await latest(.restingHeartRate, unit: bpm),
            steps: await total(.stepCount, unit: .count()),
            calories: await total(.activeEnergyBurned, unit: .kilocalorie()))
    }

    private var today: NSPredicate {
        HKQuery.predicateForSamples(withStart: Calendar.current.startOfDay(for: Date()), end: nil)
    }

    private func total(_ id: HKQuantityTypeIdentifier, unit: HKUnit) async -> Double? {
        await withCheckedContinuation { done in
            store.execute(HKStatisticsQuery(quantityType: HKQuantityType(id), quantitySamplePredicate: today,
                                            options: .cumulativeSum) { _, result, _ in
                done.resume(returning: result?.sumQuantity()?.doubleValue(for: unit))
            })
        }
    }

    private func latest(_ id: HKQuantityTypeIdentifier, unit: HKUnit) async -> Double? {
        await withCheckedContinuation { done in
            let newest = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            store.execute(HKSampleQuery(sampleType: HKQuantityType(id), predicate: today, limit: 1,
                                        sortDescriptors: [newest]) { _, samples, _ in
                let sample = samples?.first as? HKQuantitySample
                done.resume(returning: sample?.quantity.doubleValue(for: unit))
            })
        }
    }
}
