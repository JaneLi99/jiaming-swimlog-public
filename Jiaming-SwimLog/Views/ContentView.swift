import SwiftUI
import Charts

private struct PoolBackground: View {
    var body: some View {
        GeometryReader { geometry in
            Image("SwimmingPool")
                .resizable()
                .scaledToFill()
                .frame(width: geometry.size.width, height: geometry.size.height)
                .clipped()
                .ignoresSafeArea()
                .accessibilityHidden(true)
        }
        .ignoresSafeArea()
    }
}

struct ContentView: View {
    @StateObject private var health = HealthKitManager()
    @Environment(\.scenePhase) private var scenePhase
    @State private var period: SwimPeriod = .all
    @State private var showFullTrend = false
    @AppStorage("healthConnected") private var connected = false
    private var filtered: [SwimmingWorkout] { health.workouts.filter { period.includes($0.date) } }
    private var stats: SwimStats { .init(workouts: filtered) }
    var body: some View {
        TabView {
            NavigationStack { dashboard.toolbar(.hidden, for: .navigationBar) }.tabItem { Label("Overview", systemImage: "chart.bar.fill") }
            NavigationStack { history.background(PoolBackground()).toolbar(.hidden, for: .navigationBar) }.tabItem { Label("History", systemImage: "list.bullet") }
            NavigationStack { records.background(PoolBackground()).navigationTitle("Personal records") }.tabItem { Label("Records", systemImage: "trophy") }
            NavigationStack { settings.background(PoolBackground()).navigationTitle("Apple Health") }.tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .tint(Color(red: 0.35, green: 0.19, blue: 0.12))
        .task { if connected && !health.demo { await health.refresh() } }
        .onChange(of: scenePhase) {
            phase in
            if phase == .active && connected && !health.demo { Task { await health.refresh() } }
        }
    }
    
    private var periodPicker: some View {
        Picker("Period", selection: $period) { ForEach(SwimPeriod.allCases) { Text($0.rawValue).tag($0) } }.pickerStyle(.segmented)
    }
    
    private var dashboard: some View {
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
                    metric("Swims", "\(stats.count)", "figure.pool.swim", sticker: "Character22")
                    metric("Avg distance", distanceText(stats.averageDistance), "ruler", sticker: "Character25")
                    metric("Avg pace / 100 m", clockText(stats.pace), "timer", sticker: "Character23")
                    metric("Total time", clockText(stats.duration), "clock", sticker: "Character28")
                    metric("Avg time", clockText(stats.averageDuration), "stopwatch", sticker: "Character24")
                    metric(
                        "Active kcal",
                        stats.calories?.formatted(
                            .number.precision(.fractionLength(0))
                        ) ?? "—",
                        "flame",
                        sticker: "Character29"
                    )
                }
                SwimmingCalendarView(workouts: health.workouts)
                distanceChart
                if health.workouts.isEmpty { Button("Connect Apple Health") { sync() }.buttonStyle(.borderedProminent) }
                Text(health.message).font(.footnote).foregroundStyle(.secondary)
            }
            .padding()
        }
        .background(PoolBackground())
        .refreshable { if !health.demo { connected = true; await health.refresh() } }
    }
    
    private let cream = Color(red: 1, green: 0.97, blue: 0.92)
    private let cocoa = Color(red: 0.30, green: 0.16, blue: 0.11)
    private let poolBlue = Color(red: 0.18, green: 0.58, blue: 0.84)

    private var overviewHeader: some View {
        HStack(alignment: .center, spacing: 0) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Jiaming’s\nSwimLog")
                    .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                    .foregroundStyle(cocoa)
                    .fixedSize(horizontal: false, vertical: true)
                Text("EVERY LAP COUNTS")
                    .font(.caption.weight(.bold))
                    .tracking(1.2)
                    .foregroundStyle(cocoa.opacity(0.75))
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Image("Character08")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 180)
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

            Image("Character10")
                .resizable()
                .scaledToFit()
                .frame(maxWidth: 135)
                .accessibilityHidden(true)
        }
        .foregroundStyle(cocoa)
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 145, alignment: .leading)
        .background(Color(red: 0.62, green: 0.84, blue: 0.94).gradient, in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.white.opacity(0.7), lineWidth: 1))
    }

    private struct DistanceBucket: Identifiable {
        let date: Date
        let distance: Double
        var id: Date { date }
    }

    private var distanceBuckets: [DistanceBucket] {
        let calendar = Calendar.current
        let unit: Calendar.Component = .month
        let now = Date()
        guard let current = calendar.dateInterval(of: unit, for: now)?.start else { return [] }
        let monthCount = showFullTrend ? 12 : 6
        guard let start = calendar.date(byAdding: .month, value: -(monthCount - 1), to: current) else { return [] }
        let grouped = Dictionary(grouping: health.workouts) {
            calendar.dateInterval(of: unit, for: $0.date)?.start ?? $0.date
        }
        let last = current
        guard let count = calendar.dateComponents([unit], from: start, to: last).value(for: unit), count >= 0 else { return [] }
        return (0...count).compactMap { offset in
            guard let date = calendar.date(byAdding: unit, value: offset, to: start) else { return nil }
            let distance = (grouped[date] ?? []).reduce(0) { $0 + max(0, $1.distance) }
            return DistanceBucket(date: date, distance: distance)
        }
    }

    private func bucketLabel(_ date: Date) -> String {
        return date.formatted(.dateTime.month(.abbreviated).year(.twoDigits))
    }

    private var distanceChart: some View {
        let buckets = distanceBuckets
        let best = buckets.max { $0.distance < $1.distance }
        return VStack(alignment: .leading, spacing: 12) {
            Label("Monthly distance trend", systemImage: "chart.bar.fill")
                .font(.system(.headline, design: .rounded, weight: .bold))
                .foregroundStyle(cocoa)
            Text(showFullTrend ? "Last 12 months · km" : "Last 6 months · km")
                .font(.caption)
                .foregroundStyle(cocoa.opacity(0.75))
            if health.workouts.isEmpty {
                Text("No workouts yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 100)
            } else if !buckets.contains(where: { $0.distance > 0 }) {
                Text(showFullTrend ? "No distance recorded in the last 12 months." : "No distance recorded in the last 6 months.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 100)
            } else {
                if let best, best.distance > 0 {
                    Label("Best month: \(bucketLabel(best.date)) · \((best.distance / 1000).formatted(.number.precision(.fractionLength(2)))) km", systemImage: "star.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(cocoa)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(Color(red: 1, green: 0.89, blue: 0.66), in: Capsule())
                }
                Text("Distance (km)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(cocoa)
                    Chart(buckets) { bucket in
                        BarMark(
                            x: .value("Month", bucketLabel(bucket.date)),
                            y: .value("Distance (km)", bucket.distance / 1000),
                            width: .ratio(0.55)
                        )
                        .foregroundStyle(Color(red: 0.48, green: 0.78, blue: 0.94))
                        .cornerRadius(8)
                        .accessibilityLabel(bucket.date.formatted(.dateTime.month(.wide).year()))
                        .accessibilityValue("\((bucket.distance / 1000).formatted(.number.precision(.fractionLength(2)))) kilometers")
                    }
                    .chartYScale(domain: 0...max(1, (best?.distance ?? 0) / 1000 * 1.15))
                    .chartXAxis {
                        AxisMarks(values: buckets.enumerated().filter { !showFullTrend || $0.offset.isMultiple(of: 2) }.map { bucketLabel($0.element.date) }) {
                            AxisTick()
                            AxisValueLabel()
                                .foregroundStyle(cocoa)
                        }
                    }
                    .chartYAxis {
                        AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) {
                            AxisGridLine().foregroundStyle(cocoa.opacity(0.15))
                            AxisValueLabel().foregroundStyle(cocoa)
                        }
                    }
                    .frame(height: 210)
                Text("Month")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(cocoa)
            }
            if !health.workouts.isEmpty {
                Button(showFullTrend ? "Show last 6 months" : "Show last 12 months") {
                    showFullTrend.toggle()
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(poolBlue)
            }
        }
        .padding(16)
        .background(cream, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.white, lineWidth: 1))
        .shadow(color: cocoa.opacity(0.08), radius: 5, y: 3)
    }
    
    private func metric(_ name: String, _ value: String, _ icon: String, sticker: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label {
                Text(name).font(.caption.weight(.medium)).foregroundStyle(cocoa)
            } icon: {
                Image(systemName: icon).foregroundStyle(poolBlue)
            }
            HStack(alignment: .bottom, spacing: 4) {
                Text(value)
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .foregroundStyle(cocoa)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let sticker {
                    Image(sticker)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 55, height: 55)
                        .accessibilityHidden(true)
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: 76, alignment: .leading)
        .padding(14)
        .background(cream, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.white, lineWidth: 1))
        .shadow(color: cocoa.opacity(0.08), radius: 5, y: 3)
    }
    
    private var history: some View {
        SwimmingHistoryView(
            workouts: health.workouts,
            isDemo: health.demo
        )
        .refreshable {
            if !health.demo {
                connected = true
                await health.refresh()
            }
        }
    }
    
    private var records: some View {
        let all = SwimStats(workouts: health.workouts)
        return List {
            if health.demo { Text("Sample data only").foregroundStyle(.orange) }
            Section("Lifetime records") {
                metric("Longest swim", distanceText(all.longest?.distance), "ruler")
                metric("Fastest session pace / 100 m", clockText(all.fastest?.pace), "bolt")
                metric("Longest duration", clockText(all.workouts.map(\.duration).max()), "clock")
                metric("Lifetime distance", (all.distance / 1000).formatted(.number.precision(.fractionLength(2))) + " km", "trophy")
            }
        }
        .scrollContentBackground(.hidden)
    }
    private var settings: some View {
        List {
            Section("Data source") {
                Text(health.message)
                if let last = health.lastRefresh { Text("Last refreshed: \(last.formatted())").font(.caption) }
                Button("Connect / refresh Apple Health") { sync() }.disabled(health.busy)
                Button("Use sample data") { health.loadDemo() }.disabled(health.busy)
            }
            Section("Privacy") { Text("Read-only access. No health records are uploaded or written to Apple Health. Workouts are queried again when the app opens.") }
            Section("Pace") { Text("Session pace uses workout duration divided by distance. Average pace is distance-weighted. Missing distances are excluded from pace calculations.") }
        }
        .scrollContentBackground(.hidden)
    }
    private func sync() { connected = true; Task { await health.refresh() } }
}
