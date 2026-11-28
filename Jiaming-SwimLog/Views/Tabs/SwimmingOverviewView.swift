import SwiftUI

struct SwimmingOverviewView: View {
    @ObservedObject var health: HealthKitManager
    @Binding var connected: Bool
    let selectedTheme: StickerTheme
    @State private var period: SwimPeriod = .month
    private var filtered: [SwimmingWorkout] { health.workouts.filter { period.includes($0.date) } }
    private var stats: SwimStats { .init(workouts: filtered) }

    private var periodPicker: some View {
        Picker("Period", selection: $period) { ForEach(SwimPeriod.allCases) { Text($0.rawValue).tag($0) } }.pickerStyle(.segmented)
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                overviewHeader
                periodPicker
                    .padding(8)
                    .background(cream, in: Capsule())
                if health.demo { Text("DEMO DATA").font(.caption.bold()).foregroundStyle(.orange) }
                if health.busy { ProgressView("Reading Apple Health…") }
                distanceCard
                LazyVGrid(
                    columns: [
                        GridItem(.flexible()),
                        GridItem(.flexible())
                    ],
                    spacing: 12
                ) {
                    metric("Swims", "\(stats.count)", "figure.pool.swim")
                    metric("Avg distance", distanceText(stats.averageDistance), "ruler")
                    metric("Avg pace / 100 m", clockText(stats.pace), "timer")
                    metric("Total time", durationText(stats.duration), "clock")
                    metric("Avg time", durationText(stats.averageDuration), "stopwatch")
                    metric(
                        "Active kcal",
                        stats.calories?.formatted(
                            .number.precision(.fractionLength(0))
                        ) ?? "—",
                        "flame"
                    )
                }
                SwimmingCalendarView(workouts: health.workouts, theme: selectedTheme)
                SwimmingJourneyView(workouts: health.workouts, theme: selectedTheme)
                SwimmingActivityGridView(workouts: health.workouts, theme: selectedTheme)
                if health.workouts.isEmpty { Button("Connect Apple Health") { sync() }.buttonStyle(.borderedProminent) }
                Text(health.message).font(.footnote).foregroundStyle(selectedTheme.headingColor)
            }
            .padding()
        }
        .background(PoolBackground(theme: selectedTheme))
        .refreshable { if !health.demo { connected = true; await health.refresh() } }
    }
    
    private var cream: Color { selectedTheme.cardColor }
    private var cocoa: Color { selectedTheme.textColor }
    private var poolBlue: Color { selectedTheme.accentColor }

    private var overviewHeader: some View {
        HStack(alignment: .center, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Jiaming’s\nSwimLog")
                    .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                    .foregroundStyle(selectedTheme.headingColor)
                    .fixedSize(horizontal: false, vertical: true)
                Text("EVERY LAP COUNTS")
                    .font(.caption.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(selectedTheme.headingColor)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(selectedTheme.header)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: selectedTheme == .personal ? 120 : 180, maxHeight: selectedTheme == .personal ? 120 : 160)
                .accessibilityHidden(true)
        }
        .padding(18)
        .frame(minHeight: 180)

    }

    private var distanceCard: some View {
        HStack(alignment: .bottom, spacing: 4) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Total distance").font(.subheadline.weight(.medium))
                Text((stats.distance / 1000).formatted(.number.precision(.fractionLength(2))) + " km")
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .minimumScaleFactor(0.65)
                    .lineLimit(1)
                Text("\(stats.count) swimming sessions").font(.subheadline)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if selectedTheme == .luluLumei {
                Image(selectedTheme.distance)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: 135, maxHeight: 120)
                    .accessibilityHidden(true)
            }
        }
        .foregroundStyle(cocoa)
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 145, alignment: .leading)
        .background(selectedTheme.distanceColor, in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(0.7), lineWidth: 1))
    }

    private func metric(_ name: String, _ value: String, _ icon: String) -> some View {
        SwimMetricCard(name: name, value: value, icon: icon, theme: selectedTheme, compact: true)
    }

    private func sync() { connected = true; Task { await health.refresh() } }
}
