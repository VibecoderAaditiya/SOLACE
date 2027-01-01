import HealthKit

/// Reads activity, heart and sleep data. Never writes.
@MainActor
final class HealthStore: ObservableObject {
    @Published private(set) var vitals = Vitals()
    private let store = HKHealthStore()
    private let types: Set<HKObjectType> = [
        HKQuantityType(.heartRate), HKQuantityType(.restingHeartRate),
        HKQuantityType(.stepCount), HKQuantityType(.activeEnergyBurned),
        HKQuantityType(.distanceWalkingRunning), HKQuantityType(.walkingSpeed),
        HKQuantityType(.appleExerciseTime), HKCategoryType(.sleepAnalysis)
    ]

    var available: Bool { HKHealthStore.isHealthDataAvailable() }

    /// iOS only shows the permission sheet for types it has not asked about.
    @discardableResult
    func connect() async -> Bool {
        guard available else { return false }
        do {
            try await store.requestAuthorization(toShare: [], read: types)
            await refresh()
            return true
        } catch {
            print("Health access failed: \(error)")
            return false
        }
    }

    func refresh() async {
        guard available else { return }
        let bpm = HKUnit.count().unitDivided(by: .minute())
        let speed = HKUnit.meter().unitDivided(by: .second())
        vitals = Vitals(
            heart: await latest(.heartRate, unit: bpm),
            restingHeart: await latest(.restingHeartRate, unit: bpm),
            steps: await today(.stepCount, .cumulativeSum)?.sumQuantity()?.doubleValue(for: .count()),
            calories: await today(.activeEnergyBurned, .cumulativeSum)?.sumQuantity()?.doubleValue(for: .kilocalorie()),
            distanceKm: await today(.distanceWalkingRunning, .cumulativeSum)?.sumQuantity()?
                .doubleValue(for: .meterUnit(with: .kilo)),
            walkingSpeed: await today(.walkingSpeed, .discreteAverage)?.averageQuantity()?.doubleValue(for: speed),
            exerciseMinutes: await today(.appleExerciseTime, .cumulativeSum)?.sumQuantity()?.doubleValue(for: .minute()),
            heartMin: await today(.heartRate, .discreteMin)?.minimumQuantity()?.doubleValue(for: bpm),
            heartMax: await today(.heartRate, .discreteMax)?.maximumQuantity()?.doubleValue(for: bpm),
            hourlySteps: await hourlySteps(),
            sleep: await lastNight())
    }

    private var startOfDay: Date { Calendar.current.startOfDay(for: Date()) }

    private var todayOnly: NSPredicate {
        HKQuery.predicateForSamples(withStart: startOfDay, end: nil)
    }

    private func today(_ id: HKQuantityTypeIdentifier, _ options: HKStatisticsOptions) async -> HKStatistics? {
        await withCheckedContinuation { done in
            store.execute(HKStatisticsQuery(quantityType: HKQuantityType(id), quantitySamplePredicate: todayOnly,
                                            options: options) { _, result, _ in
                done.resume(returning: result)
            })
        }
    }

    private func latest(_ id: HKQuantityTypeIdentifier, unit: HKUnit) async -> Double? {
        let newest = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        let samples = await samples(HKQuantityType(id), todayOnly, limit: 1, sort: [newest])
        return (samples.first as? HKQuantitySample)?.quantity.doubleValue(for: unit)
    }

    private func samples(_ type: HKSampleType, _ predicate: NSPredicate, limit: Int,
                         sort: [NSSortDescriptor]? = nil) async -> [HKSample] {
        await withCheckedContinuation { done in
            store.execute(HKSampleQuery(sampleType: type, predicate: predicate, limit: limit,
                                        sortDescriptors: sort) { _, samples, _ in
                done.resume(returning: samples ?? [])
            })
        }
    }

    private func hourlySteps() async -> [Double] {
        let start = startOfDay
        return await withCheckedContinuation { done in
            let query = HKStatisticsCollectionQuery(
                quantityType: HKQuantityType(.stepCount), quantitySamplePredicate: todayOnly,
                options: .cumulativeSum, anchorDate: start, intervalComponents: DateComponents(hour: 1))
            query.initialResultsHandler = { _, results, _ in
                var hours: [Double] = []
                results?.enumerateStatistics(from: start, to: Date()) { item, _ in
                    hours.append(item.sumQuantity()?.doubleValue(for: .count()) ?? 0)
                }
                done.resume(returning: hours)
            }
            store.execute(query)
        }
    }

    /// Sleep between 6 pm yesterday and now.
    private func lastNight() async -> SleepSummary? {
        let from = startOfDay.addingTimeInterval(-6 * 3600)
        let asleep = Set(HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue))
        let all = await samples(HKCategoryType(.sleepAnalysis),
                                HKQuery.predicateForSamples(withStart: from, end: Date()),
                                limit: HKObjectQueryNoLimit)
            .compactMap { $0 as? HKCategorySample }
            .filter { asleep.contains($0.value) }
        guard !all.isEmpty else { return nil }

        func hours(_ list: [HKCategorySample]) -> Double {
            SleepSummary.covered(list.map { DateInterval(start: $0.startDate, end: $0.endDate) }) / 3600
        }
        return SleepSummary(
            hours: hours(all),
            deepHours: hours(all.filter { $0.value == HKCategoryValueSleepAnalysis.asleepDeep.rawValue }),
            remHours: hours(all.filter { $0.value == HKCategoryValueSleepAnalysis.asleepREM.rawValue }),
            bedtime: all.map(\.startDate).min(),
            wake: all.map(\.endDate).max())
    }
}
