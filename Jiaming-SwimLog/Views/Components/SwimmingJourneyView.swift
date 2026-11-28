import SwiftUI

private enum JourneyGoal: String, CaseIterable, Identifiable {
    case torontoBeijing = "Toronto to Beijing"
    case torontoOttawa = "Toronto to Ottawa"
    case torontoMuncie = "Toronto to Muncie"

    var id: String { rawValue }
    var kilometers: Double {
        switch self {
        case .torontoBeijing: 10_586
        case .torontoOttawa: 450
        case .torontoMuncie: 752
        }
    }


}

struct SwimmingJourneyView: View {
    let workouts: [SwimmingWorkout]
    let theme: StickerTheme
    @AppStorage("journeyGoal") private var goalName = JourneyGoal.torontoBeijing.rawValue
    @State private var showingMap = false
    @State private var mapScale: CGFloat = 1
    @GestureState private var magnification: CGFloat = 1

    private var goal: JourneyGoal { JourneyGoal(rawValue: goalName) ?? .torontoBeijing }
    private var kilometers: Double {
        workouts.reduce(0) { total, workout in
            total + (workout.distance.isFinite ? max(0, workout.distance) : 0)
        } / 1000
    }
    private var target: Double { goal.kilometers }
    private var progress: Double { kilometers / target }
    private var completedCrossings: Double { floor(progress) }
    private var legProgress: Double { progress - completedCrossings }
    private var isReturning: Bool { completedCrossings.truncatingRemainder(dividingBy: 2) >= 1 }
    private var routePosition: Double { isReturning ? 1 - legProgress : legProgress }
    private var destination: String {
        switch goal {
        case .torontoBeijing: "Beijing"
        case .torontoOttawa: "Ottawa"
        case .torontoMuncie: "Muncie"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Your swim journey", systemImage: "map")
                .font(.system(.headline, design: .rounded, weight: .bold))
            Text("Based on your lifetime swimming distance")
                .font(.caption)
            Picker("Journey", selection: Binding(
                get: { goal.rawValue },
                set: { goalName = $0 }
            )) {
                ForEach(JourneyGoal.allCases) { option in
                    Text(option.rawValue).tag(option.rawValue)
                }
            }
            .pickerStyle(.menu)
            .tint(theme.accentColor)

            HStack {
                Text("\(kilometers.formatted(.number.precision(.fractionLength(2)))) km")
                    .font(.subheadline.bold())
                Spacer()
                Text("\((legProgress * 100).formatted(.number.precision(.fractionLength(1))))%")
                    .font(.subheadline.bold())
            }
            ProgressView(value: legProgress)
                .tint(theme.accentColor)
            Text("Current leg: \(isReturning ? destination : "Toronto") → \(isReturning ? "Toronto" : destination)")
                .font(.subheadline.weight(.semibold))
            Text("\(completedCrossings.formatted(.number.precision(.fractionLength(0)))) completed crossings · \(target.formatted(.number.precision(.fractionLength(0...2)))) km each way")
                .font(.caption)

            Button {
                mapScale = 1
                showingMap = true
            } label: {
                illustratedRoute(progress: routePosition)
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.caption.bold())
                            .padding(8)
                            .background(.ultraThinMaterial, in: Circle())
                            .padding(8)
                    }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open journey map")
            .accessibilityHint("Opens a larger map that can be zoomed and panned")

            Text(explanation)
                .font(.caption2)
        }
        .foregroundStyle(theme.textColor)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.cardColor, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.white, lineWidth: 1))
        .shadow(color: theme.textColor.opacity(0.08), radius: 5, y: 3)
        .fullScreenCover(isPresented: $showingMap) {
            NavigationStack {
                GeometryReader { geometry in
                    let scale = min(max(mapScale * magnification, 1), 5)
                    ScrollView([.horizontal, .vertical]) {
                        illustratedRoute(progress: routePosition)
                            .frame(width: geometry.size.width * scale)
                            .frame(minWidth: geometry.size.width, minHeight: geometry.size.height)
                    }
                    .simultaneousGesture(
                        MagnifyGesture()
                            .updating($magnification) { value, state, _ in
                                state = value.magnification
                            }
                            .onEnded { value in
                                mapScale = min(max(mapScale * value.magnification, 1), 5)
                            }
                    )
                }
                .background(theme.cardColor)
                .navigationTitle(goal.rawValue)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Done") { showingMap = false }
                    }
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button { mapScale = max(1, mapScale / 1.5) } label: {
                            Image(systemName: "minus.magnifyingglass")
                        }
                        .accessibilityLabel("Zoom out")
                        Button { mapScale = min(5, mapScale * 1.5) } label: {
                            Image(systemName: "plus.magnifyingglass")
                        }
                        .accessibilityLabel("Zoom in")
                    }
                }
                .tint(theme.accentColor)
            }
        }
    }

    private func illustratedRoute(progress: Double) -> some View {
        // Normalized points trace the dashed line in Map1 from Toronto to Beijing.
        let beijingPoints: [CGPoint] = [
            .init(x: 0.195, y: 0.600), .init(x: 0.220, y: 0.608),
            .init(x: 0.248, y: 0.605), .init(x: 0.266, y: 0.581),
            .init(x: 0.282, y: 0.546), .init(x: 0.300, y: 0.525),
            .init(x: 0.329, y: 0.513), .init(x: 0.347, y: 0.494),
            .init(x: 0.360, y: 0.464), .init(x: 0.370, y: 0.401),
            .init(x: 0.379, y: 0.345), .init(x: 0.395, y: 0.295),
            .init(x: 0.420, y: 0.258), .init(x: 0.449, y: 0.238),
            .init(x: 0.483, y: 0.223), .init(x: 0.511, y: 0.229),
            .init(x: 0.542, y: 0.251), .init(x: 0.565, y: 0.259),
            .init(x: 0.595, y: 0.247), .init(x: 0.618, y: 0.238),
            .init(x: 0.643, y: 0.246), .init(x: 0.669, y: 0.270),
            .init(x: 0.696, y: 0.288), .init(x: 0.719, y: 0.295),
            .init(x: 0.747, y: 0.280), .init(x: 0.776, y: 0.266),
            .init(x: 0.803, y: 0.264), .init(x: 0.820, y: 0.285),
            .init(x: 0.846, y: 0.326), .init(x: 0.873, y: 0.356),
            .init(x: 0.898, y: 0.401), .init(x: 0.916, y: 0.451),
            .init(x: 0.922, y: 0.500), .init(x: 0.919, y: 0.550),
            .init(x: 0.907, y: 0.584), .init(x: 0.890, y: 0.604),
            .init(x: 0.863, y: 0.614)
        ]
        let ottawaPoints: [CGPoint] = [
            .init(x: 0.164, y: 0.806), .init(x: 0.185, y: 0.758),
            .init(x: 0.208, y: 0.720), .init(x: 0.254, y: 0.691),
            .init(x: 0.300, y: 0.664), .init(x: 0.335, y: 0.650),
            .init(x: 0.370, y: 0.660), .init(x: 0.389, y: 0.650),
            .init(x: 0.413, y: 0.610), .init(x: 0.435, y: 0.594),
            .init(x: 0.468, y: 0.584), .init(x: 0.510, y: 0.577),
            .init(x: 0.553, y: 0.581), .init(x: 0.590, y: 0.575),
            .init(x: 0.625, y: 0.569), .init(x: 0.651, y: 0.541),
            .init(x: 0.678, y: 0.522), .init(x: 0.716, y: 0.516),
            .init(x: 0.742, y: 0.510), .init(x: 0.769, y: 0.484),
            .init(x: 0.796, y: 0.430), .init(x: 0.812, y: 0.389),
            .init(x: 0.826, y: 0.341), .init(x: 0.839, y: 0.312)
        ]
        let munciePoints: [CGPoint] = [
            .init(x: 0.660, y: 0.321), .init(x: 0.653, y: 0.348),
            .init(x: 0.655, y: 0.376), .init(x: 0.660, y: 0.393),
            .init(x: 0.661, y: 0.425), .init(x: 0.655, y: 0.455),
            .init(x: 0.629, y: 0.473), .init(x: 0.605, y: 0.486),
            .init(x: 0.582, y: 0.520), .init(x: 0.562, y: 0.539),
            .init(x: 0.535, y: 0.554), .init(x: 0.500, y: 0.562),
            .init(x: 0.475, y: 0.567), .init(x: 0.425, y: 0.579),
            .init(x: 0.380, y: 0.588), .init(x: 0.345, y: 0.581),
            .init(x: 0.303, y: 0.573), .init(x: 0.280, y: 0.577),
            .init(x: 0.255, y: 0.608), .init(x: 0.239, y: 0.642),
            .init(x: 0.220, y: 0.669), .init(x: 0.200, y: 0.700),
            .init(x: 0.193, y: 0.740), .init(x: 0.180, y: 0.770),
            .init(x: 0.173, y: 0.800), .init(x: 0.173, y: 0.834)
        ]
        let isOttawa = goal == .torontoOttawa
        let isMuncie = goal == .torontoMuncie
        let points = isOttawa ? ottawaPoints : (isMuncie ? munciePoints : beijingPoints)
        let width: CGFloat = isOttawa ? 1774 : 1672
        let height: CGFloat = isOttawa ? 887 : 941
        let lengths = zip(points, points.dropFirst()).map {
            hypot(($0.1.x - $0.0.x) * width, ($0.1.y - $0.0.y) * height)
        }
        let distance = lengths.reduce(0, +) * min(max(progress, 0), 1)
        var remaining = distance
        var marker = points.last ?? .zero
        for index in lengths.indices {
            if remaining <= lengths[index] {
                let fraction = lengths[index] > 0 ? remaining / lengths[index] : 0
                marker = CGPoint(
                    x: points[index].x + (points[index + 1].x - points[index].x) * fraction,
                    y: points[index].y + (points[index + 1].y - points[index].y) * fraction
                )
                break
            }
            remaining -= lengths[index]
        }

        return GeometryReader { geometry in
            Image(isOttawa ? "MapTRTOTW" : (isMuncie ? "MapTRTMuncie" : "Map1"))
                .resizable()
                .aspectRatio(contentMode: .fit)
                .overlay {
                    progressIcon
                        .position(x: marker.x * geometry.size.width, y: marker.y * geometry.size.height)
                        .accessibilityHidden(true)
                }
        }
        .aspectRatio(width / height, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(isOttawa ? "Illustrated Toronto to Ottawa route" : (isMuncie ? "Illustrated Toronto to Muncie route" : "Illustrated Toronto to Beijing route"))
        .accessibilityValue("\((progress * 100).formatted(.number.precision(.fractionLength(1)))) percent of the route")
    }

    private var progressIcon: some View {
        Image("JourneyMarker")
            .resizable()
            .scaledToFit()
            .frame(width: 32, height: 24)
    }

    private var explanation: String {
        switch goal {
        case .torontoBeijing:
            "Approximate airport-to-airport great-circle distance. The marker shows an imagined position, not a swim route."
        case .torontoOttawa:
            "About 450 km by road as a distance comparison. The illustrated path is not a measured swim route."
        case .torontoMuncie:
            "About 752 km by road as a distance comparison. The illustrated path is not a measured swim route."
        }
    }
}

