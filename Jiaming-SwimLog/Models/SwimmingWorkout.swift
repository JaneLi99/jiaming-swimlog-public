import Foundation

struct SwimmingWorkout: Identifiable {
    let id: UUID
    let date: Date
    let distance: Double // meters
    let duration: Double // seconds, HealthKit workout duration
    let calories: Double?
    let strokes: Double?
    var pace: Double? { distance > 0 && duration > 0 ? duration / distance * 100 : nil }
    static let samples: [Self] = (0..<24).map { i in
        let d = Double(900 + (i % 7) * 150)
        return .init(id: UUID(), date: Calendar.current.date(byAdding: .day, value: -i * 4, to: .now)!, distance: d, duration: d * (1.35 + Double(i % 5) * 0.08), calories: d * 0.22, strokes: d * 0.65)
    }
}

enum SwimPeriod: String, CaseIterable, Identifiable {
    case month = "Month", year = "Year", all = "All time"
    var id: String { rawValue }
    func includes(_ date: Date, now: Date = .now) -> Bool {
        let cal = Calendar.current
        switch self {
        case .month: return cal.isDate(date, equalTo: now, toGranularity: .month)
        case .year: return cal.isDate(date, equalTo: now, toGranularity: .year)
        case .all: return true
        }
    }
}

struct SwimStats {
    let workouts: [SwimmingWorkout]
    var count: Int { workouts.count }
    var distance: Double { workouts.reduce(0) { $0 + $1.distance } }
    var duration: Double { workouts.reduce(0) { $0 + $1.duration } }
    var averageDistance: Double? { let valid = workouts.filter { $0.distance > 0 }; return valid.isEmpty ? nil : valid.reduce(0) { $0 + $1.distance } / Double(valid.count) }
    var averageDuration: Double? { count > 0 ? duration / Double(count) : nil }
    var pace: Double? { let valid = workouts.filter { $0.pace != nil }; let d = valid.reduce(0) { $0 + $1.distance }; return d > 0 ? valid.reduce(0) { $0 + $1.duration } / d * 100 : nil }
    var longest: SwimmingWorkout? { workouts.filter { $0.distance > 0 }.max { $0.distance < $1.distance } }
    var fastest: SwimmingWorkout? { workouts.filter { $0.pace != nil }.min { ($0.pace ?? .infinity) < ($1.pace ?? .infinity) } }
    var calories: Double? { let v = workouts.compactMap(\.calories); return v.isEmpty ? nil : v.reduce(0,+) }
}

func clockText(_ seconds: Double?) -> String {
    guard let seconds,
          seconds.isFinite,
          seconds >= 0 else {
        return "—"
    }

    let totalSeconds = Int(seconds.rounded())

    let hours = totalSeconds / 3600
    let minutes = (totalSeconds % 3600) / 60
    let remainingSeconds = totalSeconds % 60

    if hours > 0 {
        return String(
            format: "%d:%02d:%02d",
            hours, minutes, remainingSeconds
        )
    }

    return String(
        format: "%d:%02d",
        minutes, remainingSeconds
    )
}

func distanceText(_ meters: Double?) -> String {
    guard let meters else { return "—" }; return meters.formatted(.number.precision(.fractionLength(0))) + " m"
}
