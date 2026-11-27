import SwiftUI
import Foundation

struct SwimmingCalendarView: View {
    let workouts: [SwimmingWorkout]
    @State private var month = Date()
    @State private var selectedDay: Date? = nil
    private var calendar: Calendar { .current }
    private var monthStart: Date { calendar.dateInterval(of: .month, for: month)?.start ?? month }
    private var grouped: [Date: [SwimmingWorkout]] {
        Dictionary(grouping: workouts) { calendar.startOfDay(for: $0.date) }
    }
    private var days: [Date] {
        guard let range = calendar.range(of: .day, in: .month, for: monthStart) else { return [] }
        return range.compactMap { calendar.date(byAdding: .day, value: $0 - 1, to: monthStart) }
    }
    private var offset: Int { (calendar.component(.weekday, from: monthStart) - calendar.firstWeekday + 7) % 7 }
    private var weekdayLabels: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        return (0..<7).map { symbols[($0 + calendar.firstWeekday - 1) % 7] }
    }
    private var activeDays: Int { days.filter { grouped[$0] != nil }.count }
    private var columns: [GridItem] { Array(repeating: GridItem(.flexible(), spacing: 4), count: 7) }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Swimming calendar").font(.headline)
                Spacer()
                Image(systemName: "calendar").foregroundStyle(.cyan)
            }
            HStack {
                monthButton(-1, icon: "chevron.left")
                Spacer()
                Text(monthStart.formatted(.dateTime.month(.wide).year())).font(.subheadline.bold())
                Spacer()
                monthButton(1, icon: "chevron.right")
            }
            LazyVGrid(columns: columns, spacing: 5) {
                ForEach(0..<7, id: \.self) { index in
                    Text(weekdayLabels[index]).font(.caption.weight(.medium)).foregroundStyle(.secondary)
                }
                ForEach(0..<offset, id: \.self) { _ in
                    Color.clear.frame(height: 46).accessibilityHidden(true)
                }
                ForEach(days, id: \.self) { day in
                    dayCell(day)
                }
            }
            HStack(spacing: 5) {
                Image(systemName: "figure.pool.swim").foregroundStyle(.cyan)
                Text("Swimming day").foregroundStyle(.secondary)
                Spacer()
                Text("\(activeDays) active days").foregroundStyle(.cyan).fontWeight(.semibold)
            }.font(.caption)
            if let selectedDay {
                Divider()
                dayDetails(selectedDay)
            }
        }
        .padding(14)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20))
    }
    
    private func monthButton(_ step: Int, icon: String) -> some View {
        Button {
            if let next = calendar.date(byAdding: .month, value: step, to: monthStart) {
                month = next
                selectedDay = nil
            }
        } label: {
            Image(systemName: icon).font(.subheadline.bold()).frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(step < 0 ? "Previous month" : "Next month")
    }
    
    private func dayCell(_ day: Date) -> some View {
        let count = grouped[day]?.count ?? 0
        let active = count > 0
        let selected = selectedDay == day
        let today = calendar.isDateInToday(day)
        return Button {
            selectedDay = day
        } label: {
            VStack(spacing: 3) {
                Text("\(calendar.component(.day, from: day))")
                    .font(.subheadline.weight(today || selected ? .bold : .regular))
                Image(systemName: "figure.pool.swim")
                    .font(.system(size: 11, weight: .semibold))
                    .opacity(active ? 1 : 0)
            }
            .foregroundStyle(active ? Color.cyan : Color.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 46)
            .background(active ? Color.cyan.opacity(0.18) : Color.clear, in: RoundedRectangle(cornerRadius: 10))
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(selected ? Color.cyan : (today ? Color.secondary.opacity(0.5) : Color.clear), lineWidth: selected ? 2 : 1)
            }
        }
        buttonStyle(.plain)
            .accessibilityLabel("\(day.formatted(date: .complete, time: .omitted)), \(count) swimming sessions")
            .accessibilityAddTraits(selected ? .isSelected : [])
    }
    private func dayDetails(_ day: Date) -> some View {
        let sessions = (grouped[day] ?? []).sorted { $0.date < $1.date }
        let stats = SwimStats(workouts: sessions)
        return VStack(alignment: .leading, spacing: 10) {
            Text(day.formatted(date: .abbreviated, time: .omitted)).font(.subheadline.bold())
            if sessions.isEmpty {
                Text("No swimming workouts recorded.").font(.caption).foregroundStyle(.secondary)
            } else {
                Text("\(sessions.count) swimming \(sessions.count == 1 ? "session" : "sessions")").font(.caption).foregroundStyle(.secondary)
                HStack(alignment: .top) {
                    detail("Distance", distanceText(stats.distance > 0 ? stats.distance : nil))
                    detail("Duration", calendarDurationText(stats.duration))
                    detail("Pace / 100m", clockText(stats.pace))
                }
                if sessions.count > 1 {
                    ForEach(sessions) {
                        swim in HStack {
                            Text(swim.date.formatted(date: .omitted, time: .shortened))
                            Spacer()
                            Text(distanceText(swim.distance > 0 ? swim.distance : nil))
                            Text(calendarDurationText(swim.duration))
                        }.font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
    
    private func detail(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.caption2).foregroundStyle(.secondary)
            Text(value).font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.65)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
    private func calendarDurationText(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds >= 0, seconds < Double(Int.max) else { return "—" }
        let n = Int(seconds.rounded())
        return n >= 3600 ? String(format: "%d:%02d:%02d", n / 3600, n / 60 % 60, n % 60) : String(format: "%d:%02d", n / 60, n % 60)
    }
}
