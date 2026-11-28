import SwiftUI
import Foundation

struct SwimmingHistoryView: View {
    let workouts: [SwimmingWorkout]
    let isDemo: Bool
    let theme: StickerTheme
    @Environment(\.calendar) private var calendar
    @State private var expandedMonth: Date?

    private var cocoa: Color { theme.textColor }
    private var cream: Color { theme.cardColor }
    private var poolBlue: Color { theme.accentColor }

    private struct MonthGroup {
        let month: Date
        let sessions: [SwimmingWorkout]
    }

    private var groups: [MonthGroup] {
        Dictionary(grouping: workouts.sorted { $0.date > $1.date }) {
            calendar.dateInterval(of: .month, for: $0.date)?.start ?? $0.date
        }
        .map { MonthGroup(month: $0.key, sessions: $0.value) }
        .sorted { $0.month > $1.month }
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                header
                if isDemo {
                    Label("Sample data only", systemImage: "info.circle")
                        .font(.caption)
                        .foregroundStyle(theme.headingColor)
                }

                Label("Swim records", systemImage: "calendar")
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .foregroundStyle(theme.headingColor)

                if workouts.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "figure.pool.swim")
                            .font(.largeTitle)
                            .foregroundStyle(poolBlue)
                        Text("No swimming workouts yet.")
                            .font(.subheadline)
                            .foregroundStyle(cocoa)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(24)
                    .background(cream, in: RoundedRectangle(cornerRadius: 20))
                }

                ForEach(groups, id: \.month) { group in
                    DisclosureGroup(
                        isExpanded: Binding(
                            get: { expandedMonth == group.month },
                            set: { expandedMonth = $0 ? group.month : nil }
                        )
                    ) {
                        VStack(spacing: 12) {
                            ForEach(group.sessions) { workout in
                                workoutCard(workout)
                            }
                        }
                        .padding(.top, 12)
                    } label: {
                        HStack {
                            Text(group.month.formatted(.dateTime.month(.wide).year()))
                                .font(.headline)
                            Spacer()
                            Text("\(group.sessions.count) workouts")
                                .font(.caption)
                        }
                    }
                    .tint(cocoa)
                    .foregroundStyle(cocoa)
                    .padding(14)
                    .background(cream.opacity(0.95), in: RoundedRectangle(cornerRadius: 20))
                }
            }
            .padding()
        }
    }

    private var header: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Swim history")
                    .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                    .foregroundStyle(theme.headingColor)
                Text("Every swim is a step forward.")
                    .font(.subheadline)
                    .foregroundStyle(theme.headingColor)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(theme.header)
                .resizable()
                .scaledToFit()
                .frame(width: 110, height: 120)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 150)
    }

    private func workoutCard(_ workout: SwimmingWorkout) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .center, spacing: 12) {
                VStack(spacing: 4) {
                    Text(workout.date.formatted(.dateTime.month(.abbreviated).day()))
                        .font(.subheadline.bold())
                    Text(workout.date.formatted(.dateTime.weekday(.abbreviated)))
                        .font(.caption)
                }
                .foregroundStyle(cocoa)
                .frame(width: 66)
                .frame(minHeight: 62)
                .background(Color(red: 0.98, green: 0.91, blue: 0.82), in: RoundedRectangle(cornerRadius: 14))

                VStack(alignment: .leading, spacing: 5) {
                    Label(distanceText(workout.distance > 0 ? workout.distance : nil), systemImage: "figure.pool.swim")
                        .font(.system(.title3, design: .rounded, weight: .bold))
                        .foregroundStyle(cocoa)
                    Text(workout.date.formatted(date: .omitted, time: .shortened))
                        .font(.caption)
                        .foregroundStyle(cocoa.opacity(0.7))
                }
                .frame(maxWidth: .infinity, alignment: .leading)

            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 115), alignment: .leading)], alignment: .leading, spacing: 10) {
                metric("Duration", durationText(workout.duration), "clock")
                metric("Pace / 100 m", clockText(workout.pace), "timer")
                metric("Active calories", workout.calories.map { $0.formatted(.number.precision(.fractionLength(0))) + " kcal" } ?? "—", "flame")
                metric("Strokes", workout.strokes.map { $0.formatted(.number.precision(.fractionLength(0))) } ?? "—", "water.waves")
            }
        }
        .padding(14)
        .background(cream, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.white, lineWidth: 1))
        .shadow(color: cocoa.opacity(0.08), radius: 5, y: 3)
    }

    private func metric(_ label: String, _ value: String, _ icon: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: icon).foregroundStyle(poolBlue)
            VStack(alignment: .leading, spacing: 2) {
                Text(label).font(.caption2).foregroundStyle(cocoa.opacity(0.75))
                Text(value).font(.caption.weight(.semibold)).foregroundStyle(cocoa)
            }
        }
    }

}

