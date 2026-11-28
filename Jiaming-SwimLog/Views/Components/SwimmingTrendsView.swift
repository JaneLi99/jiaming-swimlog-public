import SwiftUI
import Charts

private struct MonthlySwim: Identifiable {
    let date: Date
    let distance: Double
    let count: Int
    let pace: Double?
    let paceSegment: Int
    var id: Date { date }

    var label: String { date.formatted(.dateTime.month(.abbreviated).year(.twoDigits)) }
}

struct SwimmingTrendsView: View {
    let workouts: [SwimmingWorkout]
    let theme: StickerTheme
    @State private var showFullTrend = false

    private var months: [MonthlySwim] {
        let calendar = Calendar.current
        guard let current = calendar.dateInterval(of: .month, for: .now)?.start,
              let start = calendar.date(byAdding: .month, value: showFullTrend ? -11 : -5, to: current) else { return [] }
        let grouped = Dictionary(grouping: workouts) {
            calendar.dateInterval(of: .month, for: $0.date)?.start ?? $0.date
        }
        var segment = 0
        var previousHadPace = false
        return (0..<(showFullTrend ? 12 : 6)).compactMap { index in
            guard let date = calendar.date(byAdding: .month, value: index, to: start) else { return nil }
            let swims = grouped[date] ?? []
            let distances = swims.filter { $0.distance.isFinite && $0.distance > 0 }
            let validPace = distances.filter { $0.duration.isFinite && $0.duration > 0 }
            let totalDistance = validPace.reduce(0) { $0 + $1.distance }
            let pace = totalDistance > 0 ? validPace.reduce(0) { $0 + $1.duration } / totalDistance * 100 : nil
            if pace != nil && !previousHadPace { segment += 1 }
            previousHadPace = pace != nil
            return MonthlySwim(date: date, distance: distances.reduce(0) { $0 + $1.distance },
                               count: swims.count, pace: pace, paceSegment: segment)
        }
    }

    private var barColor: Color {
        theme == .luluLumei ? Color(red: 0.48, green: 0.78, blue: 0.94) : Color(red: 0.72, green: 0.32, blue: 0.24)
    }

    var body: some View {
        let values = months
        let axisLabels = values.enumerated().filter { !showFullTrend || $0.offset.isMultiple(of: 2) }.map { $0.element.label }
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Your trends")
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .foregroundStyle(theme.headingColor)
                Spacer()
                Button(showFullTrend ? "6 months" : "12 months") { showFullTrend.toggle() }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(theme.accentColor)
                    .padding(8)
                    .background(theme.cardColor, in: Capsule())
            }

            chartCard("Monthly distance", subtitle: "Total kilometers") {
                if values.contains(where: { $0.distance > 0 }) {
                    Chart(values) { month in
                        BarMark(x: .value("Month", month.label), y: .value("Distance (km)", month.distance / 1000), width: .ratio(0.55))
                            .foregroundStyle(barColor)
                            .cornerRadius(6)
                            .accessibilityLabel(month.date.formatted(.dateTime.month(.wide).year()))
                            .accessibilityValue("\((month.distance / 1000).formatted(.number.precision(.fractionLength(2)))) kilometers")
                    }
                    .chartXScale(domain: values.map(\.label))
                    .chartXAxis {
                        AxisMarks(values: axisLabels) { value in
                            AxisTick()
                            AxisValueLabel {
                                if let label = value.as(String.self), let month = values.first(where: { $0.label == label }) {
                                    Text(month.date.formatted(.dateTime.month(.abbreviated)))
                                        .font(.caption2)
                                        .fixedSize()
                                        .foregroundStyle(theme.textColor)
                                }
                            }
                        }
                    }
                    .chartYAxis { AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { AxisGridLine(); AxisValueLabel().foregroundStyle(theme.textColor) } }
                    .frame(height: 200)
                } else {
                    emptyMessage("No distance recorded in this period.")
                }
            }

            chartCard("Average pace", subtitle: "Minutes:seconds per 100 m · lower is faster") {
                if values.contains(where: { $0.pace != nil }) {
                    Chart(values) { month in
                        if let pace = month.pace {
                            LineMark(x: .value("Month", month.label), y: .value("Pace (seconds per 100 m)", pace), series: .value("Segment", month.paceSegment))
                                .foregroundStyle(theme.accentColor)
                                .lineStyle(StrokeStyle(lineWidth: 3))
                            PointMark(x: .value("Month", month.label), y: .value("Pace (seconds per 100 m)", pace))
                                .foregroundStyle(theme.accentColor)
                                .accessibilityLabel(month.date.formatted(.dateTime.month(.wide).year()))
                                .accessibilityValue("\(clockText(pace)) per 100 meters")
                        }
                    }
                    .chartXScale(domain: values.map(\.label))
                    .chartXAxis {
                        AxisMarks(values: axisLabels) { value in
                            AxisTick()
                            AxisValueLabel {
                                if let label = value.as(String.self), let month = values.first(where: { $0.label == label }) {
                                    Text(month.date.formatted(.dateTime.month(.abbreviated)))
                                        .font(.caption2)
                                        .fixedSize()
                                        .foregroundStyle(theme.textColor)
                                }
                            }
                        }
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                            AxisGridLine()
                            AxisValueLabel {
                                if let seconds = value.as(Double.self) {
                                    Text(clockText(seconds)).foregroundStyle(theme.textColor)
                                }
                            }
                        }
                    }
                    .frame(height: 200)
                    Text("Distance-weighted; months without valid pace are left blank.")
                        .font(.caption2)
                } else {
                    emptyMessage("No valid pace data in this period.")
                }
            }

            chartCard("Swims per month", subtitle: "Number of swimming sessions") {
                if values.contains(where: { $0.count > 0 }) {
                    Chart(values) { month in
                        BarMark(x: .value("Month", month.label), y: .value("Swims", month.count), width: .ratio(0.55))
                            .foregroundStyle(barColor)
                            .cornerRadius(6)
                            .accessibilityLabel(month.date.formatted(.dateTime.month(.wide).year()))
                            .accessibilityValue("\(month.count) swimming sessions")
                    }
                    .chartXScale(domain: values.map(\.label))
                    .chartXAxis {
                        AxisMarks(values: axisLabels) { value in
                            AxisTick()
                            AxisValueLabel {
                                if let label = value.as(String.self), let month = values.first(where: { $0.label == label }) {
                                    Text(month.date.formatted(.dateTime.month(.abbreviated)))
                                        .font(.caption2)
                                        .fixedSize()
                                        .foregroundStyle(theme.textColor)
                                }
                            }
                        }
                    }
                    .chartYAxis { AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { AxisGridLine(); AxisValueLabel().foregroundStyle(theme.textColor) } }
                    .frame(height: 200)
                } else {
                    emptyMessage("No swims in this period.")
                }
            }
        }
    }

    private func chartCard<Content: View>(_ title: String, subtitle: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.system(.headline, design: .rounded, weight: .bold))
            Text(subtitle).font(.caption)
            content()
        }
        .foregroundStyle(theme.textColor)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(theme.cardColor, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.white, lineWidth: 1))
        .shadow(color: theme.textColor.opacity(0.08), radius: 5, y: 3)
    }

    private func emptyMessage(_ message: String) -> some View {
        Text(message).font(.subheadline).frame(maxWidth: .infinity, minHeight: 80)
    }
}
