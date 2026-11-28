import SwiftUI

struct SwimmingRecordsView: View {
    let workouts: [SwimmingWorkout]
    let isDemo: Bool
    let selectedTheme: StickerTheme

    var body: some View {
        let all = SwimStats(workouts: workouts)
        return ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Progress")
                            .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                        Text("Lifetime records").font(.subheadline)
                    }
                    .foregroundStyle(selectedTheme.headingColor)
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Image(selectedTheme.header)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 110, height: 120)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 150)
                if isDemo {
                    Text("Sample data only")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(selectedTheme.textColor)
                        .padding(8)
                        .background(selectedTheme.cardColor, in: Capsule())
                }
                metric("Longest swim", distanceText(all.longest?.distance), "ruler")
                metric("Fastest session pace / 100 m", clockText(all.fastest?.pace), "bolt")
                metric("Longest duration", durationText(all.workouts.map(\.duration).max()), "clock")
                metric("Lifetime distance", (all.distance / 1000).formatted(.number.precision(.fractionLength(2))) + " km", "trophy")
                SwimmingTrendsView(workouts: workouts, theme: selectedTheme)
            }
            .padding()
        }
    }
    private func metric(_ name: String, _ value: String, _ icon: String) -> some View {
        SwimMetricCard(name: name, value: value, icon: icon, theme: selectedTheme)
    }
}
