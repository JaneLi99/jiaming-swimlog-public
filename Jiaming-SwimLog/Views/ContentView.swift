import SwiftUI
import UIKit

enum StickerTheme: String, CaseIterable, Identifiable {
    case luluLumei = "Lulu & Lumei"
    case personal = "Our memories"

    var id: String { rawValue }
    var displayName: String { self == .personal ? "Jiaming’s Style" : rawValue }
    var background: String { self == .luluLumei ? "SwimmingPool" : "WorldMap" }
    var cardColor: Color {
        self == .luluLumei ? Color(red: 1, green: 0.97, blue: 0.92) : Color(red: 0.98, green: 0.91, blue: 0.84)
    }
    var textColor: Color {
        self == .luluLumei ? Color(red: 0.30, green: 0.16, blue: 0.11) : Color(red: 0.18, green: 0.17, blue: 0.22)
    }
    var accentColor: Color {
        self == .luluLumei ? Color(red: 0.12, green: 0.42, blue: 0.65) : Color(red: 0.59, green: 0.19, blue: 0.14)
    }
    var headingColor: Color { self == .luluLumei ? textColor : .white }
    var distanceColor: Color {
        self == .luluLumei ? Color(red: 0.80, green: 0.92, blue: 0.97) : Color(red: 0.98, green: 0.88, blue: 0.77)
    }
    var header: String { self == .luluLumei ? "Character08" : "Character14" }
    var distance: String { self == .luluLumei ? "Character10" : "Character15" }
}

struct PoolBackground: View {
    let theme: StickerTheme

    var body: some View {
        GeometryReader { geometry in
            Image(theme.background)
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

struct SwimMetricCard: View {
    let name: String
    let value: String
    let icon: String
    let theme: StickerTheme
    var compact = false
    private var cream: Color { theme.cardColor }
    private var cocoa: Color { theme.textColor }
    private var poolBlue: Color { theme.accentColor }

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 6 : 12) {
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
            }
        }
        .frame(maxWidth: .infinity, minHeight: compact ? 56 : 76, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, compact ? 10 : 14)
        .background(cream, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.white, lineWidth: 1))
        .shadow(color: cocoa.opacity(0.08), radius: 5, y: 3)
    }
    
}

private enum TabSticker {
    static let overview = icon(named: "Character19")
    static let history = icon(named: "Character17")
    static let progress = icon(named: "Character18")
    static let settings = icon(named: "Character20")

    private static func icon(named name: String) -> UIImage {
        guard let image = UIImage(named: name), image.size.width > 0, image.size.height > 0 else {
            return UIImage(systemName: "figure.pool.swim") ?? UIImage()
        }

        // Keep the swimming artwork centered despite its transparent margins.
        let artwork: UIImage
        if let source = image.cgImage {
            let crop = CGRect(x: 0, y: CGFloat(source.height) * 0.15,
                              width: CGFloat(source.width), height: CGFloat(source.height) * 0.70)
            if let cropped = source.cropping(to: crop) {
                artwork = UIImage(cgImage: cropped, scale: image.scale, orientation: image.imageOrientation)
            } else {
                artwork = image
            }
        } else {
            artwork = image
        }

        let size = CGSize(width: 46, height: 40)
        let scale = min(size.width / artwork.size.width, size.height / artwork.size.height)
        let imageSize = CGSize(width: artwork.size.width * scale, height: artwork.size.height * scale)
        let rect = CGRect(x: (size.width - imageSize.width) / 2, y: (size.height - imageSize.height) / 2,
                          width: imageSize.width, height: imageSize.height)
        return UIGraphicsImageRenderer(size: size).image { _ in artwork.draw(in: rect) }
            .withRenderingMode(.alwaysOriginal)
    }
}

struct ContentView: View {
    @StateObject private var health = HealthKitManager()
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("healthConnected") private var connected = false
    @AppStorage("stickerTheme") private var theme = StickerTheme.luluLumei.rawValue
    private var selectedTheme: StickerTheme { StickerTheme(rawValue: theme) ?? .luluLumei }

    var body: some View {
        TabView {
            NavigationStack {
                SwimmingOverviewView(health: health, connected: $connected, selectedTheme: selectedTheme)
                    .toolbar(.hidden, for: .navigationBar)
            }.tabItem { Label { Text("Overview") } icon: { Image(uiImage: TabSticker.overview) } }
            NavigationStack {
                SwimmingHistoryView(workouts: health.workouts, isDemo: health.demo, theme: selectedTheme)
                    .refreshable { if !health.demo { connected = true; await health.refresh() } }
                    .background(PoolBackground(theme: selectedTheme))
                    .toolbar(.hidden, for: .navigationBar)
            }.tabItem { Label { Text("History") } icon: { Image(uiImage: TabSticker.history) } }
            NavigationStack {
                SwimmingRecordsView(workouts: health.workouts, isDemo: health.demo, selectedTheme: selectedTheme)
                    .background(PoolBackground(theme: selectedTheme))
                    .toolbar(.hidden, for: .navigationBar)
            }.tabItem { Label { Text("Progress") } icon: { Image(uiImage: TabSticker.progress) } }
            NavigationStack {
                SwimmingSettingsView(health: health, connected: $connected, theme: $theme, selectedTheme: selectedTheme)
                    .background(PoolBackground(theme: selectedTheme))
                    .toolbar(.hidden, for: .navigationBar)
            }.tabItem { Label { Text("Settings") } icon: { Image(uiImage: TabSticker.settings) } }
        }
        .tint(selectedTheme.accentColor)
        .task { if connected && !health.demo { await health.refresh() } }
        .onChange(of: scenePhase) { phase in
            if phase == .active && connected && !health.demo { Task { await health.refresh() } }
        }
    }

}
