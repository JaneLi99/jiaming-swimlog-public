import Foundation
import HealthKit
import SwiftUI

@MainActor final class HealthKitManager: ObservableObject {
    @Published private(set) var workouts: [SwimmingWorkout] = []
    @Published private(set) var busy = false
    @Published private(set) var message = "Connect Apple Health to read your swimming workouts."
    @Published private(set) var lastRefresh: Date?
    @Published private(set) var demo = false
    private let store = HKHealthStore()
    var available: Bool { HKHealthStore.isHealthDataAvailable() }
    func loadDemo() { workouts = SwimmingWorkout.samples; demo = true; lastRefresh = nil; message = "Sample data only — not your Apple Health records." }
    func refresh() async {
        guard !busy else { return }
        guard available else { message = "HealthKit is unavailable on this device. Try demo data."; return }
        busy = true; defer { busy = false }
        do {
            let distance = HKQuantityType(.distanceSwimming)
            let energy = HKQuantityType(.activeEnergyBurned)
            let strokes = HKQuantityType(.swimmingStrokeCount)
            let read: Set<HKObjectType> = [HKObjectType.workoutType(), distance, energy, strokes]
            try await store.requestAuthorization(toShare: [], read: read)
            let predicate = HKQuery.predicateForWorkouts(with: .swimming)
            let descriptor = HKSampleQueryDescriptor(predicates: [.workout(predicate)], sortDescriptors: [SortDescriptor(\HKWorkout.startDate, order: .reverse)])
            let results = try await descriptor.result(for: store)
            workouts = results.map { w in
                let meters = w.statistics(for: distance)?.sumQuantity()?.doubleValue(for: .meter()) ?? w.totalDistance?.doubleValue(for: .meter()) ?? 0
                let kcal = w.statistics(for: energy)?.sumQuantity()?.doubleValue(for: .kilocalorie()) ?? w.totalEnergyBurned?.doubleValue(for: .kilocalorie())
                let count = w.statistics(for: strokes)?.sumQuantity()?.doubleValue(for: .count())
                return SwimmingWorkout(id: w.uuid, date: w.startDate, distance: meters, duration: w.duration, calories: kcal, strokes: count)
            }
            demo = false; lastRefresh = .now
            message = workouts.isEmpty ? "No swimming workouts returned. Check Health app permissions and that your Watch workouts have synced. Apple does not disclose whether read access was denied." : "Loaded \(workouts.count) swimming workouts from Apple Health."
        } catch { message = "HealthKit error: \(error.localizedDescription)" }
    }
}
