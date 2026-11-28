import SwiftUI

struct SwimmingSettingsView: View {
    @ObservedObject var health: HealthKitManager
    @Binding var connected: Bool
    @Binding var theme: String
    let selectedTheme: StickerTheme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Settings")
                            .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                        Text("Make SwimLog yours")
                            .font(.subheadline)
                    }
                    .foregroundStyle(selectedTheme.headingColor)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(selectedTheme.header)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: 130)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 150)

                settingsCard("Appearance", icon: "paintpalette") {
                    Picker("Sticker theme", selection: $theme) {
                        ForEach(StickerTheme.allCases) { option in
                            Text(option.displayName).tag(option.rawValue)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(selectedTheme.accentColor)
                }
                settingsCard("Data source", icon: "heart.text.square") {
                    Text(health.message)
                    if let last = health.lastRefresh {
                        Text("Last refreshed: \(last.formatted())")
                            .font(.caption)
                    }
                    Button("Connect / refresh Apple Health") {
                        connected = true
                        Task { await health.refresh() }
                    }
                    .disabled(health.busy)
                    Button("Use sample data") { health.loadDemo() }
                        .disabled(health.busy)
                }
                settingsCard("Privacy", icon: "lock.shield") {
                    Text("Read-only access. No health records are uploaded or written to Apple Health. Workouts are queried again when the app opens.")
                }
                settingsCard("Pace", icon: "timer") {
                    Text("Session pace uses workout duration divided by distance. Average pace is distance-weighted. Missing distances are excluded from pace calculations.")
                }
            }
            .padding()
        }
        .tint(selectedTheme.accentColor)
    }

    private func settingsCard<Content: View>(
        _ title: String,
        icon: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.system(.headline, design: .rounded, weight: .bold))
                .foregroundStyle(selectedTheme.accentColor)
            content()
                .font(.subheadline)
                .foregroundStyle(selectedTheme.textColor)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(selectedTheme.cardColor, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.white, lineWidth: 1))
        .shadow(color: selectedTheme.textColor.opacity(0.08), radius: 5, y: 3)
    }
}

