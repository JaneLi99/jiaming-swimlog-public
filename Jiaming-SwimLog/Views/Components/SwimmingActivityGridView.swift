import SwiftUI

struct SwimmingActivityGridView: View {
    let workouts: [SwimmingWorkout]
    let theme: StickerTheme

    @Environment(\.calendar) private var calendar
    @State private var selectedDay: Date?
    @State private var selectedYear: Int?
    private var currentYear: Int { calendar.component(.year, from: .now) }
    private var availableYears: [Int] {
        let years = workouts.map { calendar.component(.year, from: $0.date) }.filter { $0 <= currentYear }
        return Array(Set(years + [currentYear])).sorted(by: >)
    }

    private struct Day: Identifiable {
        let date: Date
        let sessions: Int
        let distance: Double
        let hasDistance: Bool
        var id: Date { date }
    }

    private struct Week: Identifiable {
        let start: Date
        let days: [Day?]
        let monthLabel: Date?
        var id: Date { start }
    }

    private var weeks: [Week] {
        let today = calendar.startOfDay(for: .now)
        let firstDay: Date
        let endDay: Date
        if (selectedYear ?? currentYear) == currentYear {
            guard let yearAgo = calendar.date(byAdding: .year, value: -1, to: today),
                  let start = calendar.date(byAdding: .day, value: 1, to: yearAgo) else { return [] }
            firstDay = start
            endDay = today
        } else {
            guard let dateInYear = calendar.date(from: DateComponents(year: selectedYear, month: 1, day: 1)),
                  let yearInterval = calendar.dateInterval(of: .year, for: dateInYear),
                  let lastDay = calendar.date(byAdding: .day, value: -1, to: yearInterval.end) else { return [] }
            firstDay = yearInterval.start
            endDay = lastDay
        }
        guard let firstWeek = calendar.dateInterval(of: .weekOfYear, for: firstDay)?.start,
              let lastWeek = calendar.dateInterval(of: .weekOfYear, for: endDay)?.start,
              let count = calendar.dateComponents([.weekOfYear], from: firstWeek, to: lastWeek).weekOfYear else { return [] }
        let grouped = Dictionary(grouping: workouts) { calendar.startOfDay(for: $0.date) }
        return (0...count).compactMap { index in
            guard let start = calendar.date(byAdding: .weekOfYear, value: index, to: firstWeek) else { return nil }
            let dates = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
            let days: [Day?] = dates.map { date in
                guard date >= firstDay && date <= endDay else { return nil }
                let sessions = grouped[date] ?? []
                let valid = sessions.filter { $0.distance.isFinite && $0.distance > 0 }
                return Day(date: date, sessions: sessions.count,
                           distance: valid.reduce(0) { $0 + $1.distance },
                           hasDistance: !valid.isEmpty)
            }
            let monthLabel = index == 0 ? firstDay : dates.first {
                $0 >= firstDay && $0 <= endDay && calendar.component(.day, from: $0) == 1
            }
            return Week(start: start, days: days, monthLabel: monthLabel)
        }
    }

    private func level(for day: Day) -> Int {
        guard day.sessions > 0 else { return 0 }
        guard day.hasDistance, day.distance >= 1_000 else { return 1 }
        if day.distance < 2_000 { return 2 }
        if day.distance < 3_000 { return 3 }
        return 4
    }

    private func color(for level: Int) -> Color {
        let base = theme == .luluLumei ? Color(red: 0.08, green: 0.40, blue: 0.65) : Color(red: 0.55, green: 0.14, blue: 0.10)
        if level == 0 { return theme.textColor.opacity(0.12) }
        return base.opacity([0.0, 0.28, 0.48, 0.72, 1.0][level])
    }

    private func description(for day: Day) -> String {
        let date = day.date.formatted(date: .complete, time: .omitted)
        guard day.sessions > 0 else { return "\(date): no swims" }
        let count = day.sessions == 1 ? "1 swim" : "\(day.sessions) swims"
        guard day.hasDistance else { return "\(date): \(count), distance unavailable" }
        return "\(date): \(count), \(day.distance.formatted(.number.precision(.fractionLength(0)))) meters"
    }

    var body: some View {
        let activityWeeks = weeks
        let activityDays = activityWeeks.flatMap { $0.days.compactMap { $0 } }
        let weekdaySymbols = calendar.veryShortStandaloneWeekdaySymbols
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Swim activity", systemImage: "square.grid.3x3.fill")
                    .font(.system(.headline, design: .rounded, weight: .bold))
                Spacer()
                Picker("Year", selection: Binding(
                    get: { selectedYear ?? currentYear },
                    set: { selectedYear = $0; selectedDay = nil }
                )) {
                    ForEach(availableYears, id: \.self) { year in
                        Text(String(year)).tag(year)
                    }
                }
                .pickerStyle(.menu)
                .tint(theme.accentColor)
            }
            Text("\(activityDays.filter { $0.sessions > 0 }.count) swimming days")
                .font(.subheadline.weight(.semibold))

            HStack(alignment: .top, spacing: 4) {
                VStack(spacing: 2) {
                    Color.clear.frame(width: 14, height: 18)
                    ForEach(0..<7) { index in
                        let weekday = (index + calendar.firstWeekday - 1) % 7
                        Text([1, 3, 5].contains(weekday) ? weekdaySymbols[weekday] : "")
                            .font(.caption2)
                            .frame(width: 14, height: 12)
                            .accessibilityHidden(true)
                    }
                }
                ScrollViewReader { proxy in
                    ScrollView(.horizontal) {
                        HStack(alignment: .top, spacing: 2) {
                            ForEach(activityWeeks) { week in
                                VStack(spacing: 2) {
                                    ZStack(alignment: .leading) {
                                        Color.clear
                                        if let month = week.monthLabel {
                                            Text(month.formatted(.dateTime.month(.abbreviated)))
                                                .font(.caption2)
                                                .fixedSize()
                                        }
                                    }
                                    .frame(width: 12, height: 18, alignment: .leading)
                                    ForEach(0..<week.days.count, id: \.self) { index in
                                        if let day = week.days[index] {
                                            Button {
                                                selectedDay = day.date
                                            } label: {
                                                RoundedRectangle(cornerRadius: 3)
                                                    .fill(color(for: level(for: day)))
                                                    .frame(width: 12, height: 12)
                                                    .overlay {
                                                        RoundedRectangle(cornerRadius: 3)
                                                            .strokeBorder(selectedDay == day.date ? theme.textColor : .clear, lineWidth: 2)
                                                    }
                                            }
                                            .buttonStyle(.plain)
                                            .accessibilityLabel(description(for: day))
                                            .accessibilityAddTraits(selectedDay == day.date ? .isSelected : [])
                                        } else {
                                            Color.clear.frame(width: 12, height: 12).accessibilityHidden(true)
                                        }
                                    }
                                }
                                .id(week.id)
                            }
                        }
                        .padding(2)
                    }
                    .onAppear {
                        if let last = activityWeeks.last { proxy.scrollTo(last.id, anchor: .trailing) }
                    }
                    .onChange(of: selectedYear) {
                        if selectedYear == nil || selectedYear == currentYear {
                            if let last = activityWeeks.last { proxy.scrollTo(last.id, anchor: .trailing) }
                        } else if let first = activityWeeks.first {
                            proxy.scrollTo(first.id, anchor: .leading)
                        }
                    }
                }
            }

            HStack(spacing: 5) {
                Text("Less").font(.caption2)
                ForEach(0..<5) { level in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(color(for: level))
                        .frame(width: 15, height: 15)
                        .accessibilityHidden(true)
                }
                Text("More").font(.caption2)
            }
            Text("Swim distance: under 1 km, 1–2 km, 2–3 km, 3+ km. Swims without distance use the lightest shade.")
                .font(.caption2)

            if let selectedDay, let day = activityDays.first(where: { $0.date == selectedDay }) {
                Text(description(for: day))
                    .font(.caption.weight(.semibold))
            }
        }
        .foregroundStyle(theme.textColor)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(theme.cardColor, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.white, lineWidth: 1))
        .shadow(color: theme.textColor.opacity(0.08), radius: 5, y: 3)
    }
}
