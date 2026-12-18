import SwiftUI
import StoreKit

struct SettingsView: View {
    let model: ConsoleViewModel
    @State private var authorized = false
    @State private var manage = false
    @State private var status = ""
    @Environment(\.scenePhase) private var phase

    var body: some View {
        @Bindable var prefs = model.prefs
        let p = model.palette
        VStack {
            HStack {
                Text("Settings").font(.title.bold())
                Spacer()
                Button("Done") { model.router.panel = nil }
            }
            ScrollView {
                VStack(spacing: 16) {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())]) {
                        ForEach(HardwareTheme.allCases) { theme in
                            let swatch = HardwareThemePalette.palette(for: theme)
                            Button { model.applyTheme(theme) } label: {
                                VStack {
                                    ZStack {
                                        MachinedDial(palette: swatch, diameter: 86, radians: 0.55, graduations: 60)
                                        DialHub().frame(width: 35, height: 35)
                                    }
                                    .shadow(color: swatch.wheelRimShadow, radius: 4, y: 4)
                                    .overlay(alignment: .topTrailing) {
                                        if theme == model.theme {
                                            Image(systemName: "checkmark.circle.fill").foregroundStyle(swatch.hardwareAccent)
                                                .background(.black, in: Circle()).offset(x: 13)
                                        } else if !model.gate.allows(theme) {
                                            Text("PRO").font(HardwareType.label).offset(x: 14)
                                        }
                                    }
                                    Text(theme.displayName).font(HardwareType.label)
                                }.padding(12).frame(maxWidth: .infinity).foregroundStyle(swatch.primaryInk)
                                    .background(KeySurface(palette: swatch))
                                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme == model.theme ? swatch.hardwareAccent : swatch.chassisBorder, lineWidth: theme == model.theme ? 2 : 1))
                            }.buttonStyle(.plain).accessibilityIdentifier("theme_" + theme.rawValue)
                        }
                    }
                    if model.isPro {
                        Button("Match Home Screen icon") {
                            Task { do { try await AlternateIconManager.setIcon(for: model.theme) } catch { status = error.localizedDescription } }
                        }
                    }
                    Toggle("Dial and switch sounds", isOn: $prefs.soundFXEnabled)
                        .onChange(of: prefs.soundFXEnabled) { _, value in Task { await model.services.audio.setSoundFXEnabled(value) } }
                    Toggle("Haptic feedback", isOn: $prefs.hapticsEnabled)
                        .onChange(of: prefs.hapticsEnabled) { _, value in model.services.tactile.isEnabled = value }
                    Toggle("24-Hour Clock", isOn: $prefs.use24HourClock)
                    Toggle("Open dock in landscape", isOn: $prefs.autoLandscapeDockEnabled)
                    Divider()
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    } label: {
                        HStack {
                            HardwareLEDIndicator(isLit: true, color: authorized ? p.accentSecondary : p.hardwareAccent)
                            Text(authorized ? "ALARMKIT AUTHORIZED" : "PERMISSION REQUIRED")
                        }
                    }
                    IndustrialKeycapButton(palette: p, action: testRing) { Text("TEST REAL ALARM IN 10 SECONDS") }
                    membership
                    Button("Restore Purchases") {
                        Task { status = await model.billing.restorePurchases() ? "Pro restored." : "No active purchases found." }
                    }
                    if !status.isEmpty { Text(status).font(.caption) }
                    DisclosureGroup("Privacy Policy") {
                        Text("Data Not Collected. Your alarms and history stay on your device and may sync through your private iCloud account. Apple handles purchases. No advertising or tracking SDKs.")
                    }
                    DisclosureGroup("Support & FAQ") {
                        Text("Enable Alarms in Settings, check your alert volume and test a real alarm before relying on it. Hold the corner bolt for 12 seconds to force mute and break the streak.")
                        Link("Support", destination: URL(string: "https://detentapp.com/support")!)
                    }
                    #if DEBUG
                    DisclosureGroup("Diagnostics") { DebugDiagnosticsView(model: model) }
                    #endif
                }.padding(.horizontal, 4).padding(.vertical).font(HardwareType.body).tint(p.accentSecondary)
            }
        }.padding(18).background(HardwareChassisBackground(palette: p)).foregroundStyle(p.primaryInk)
        .task(id: phase) { authorized = await model.services.scheduler.authorizationStatus() == .authorized }
        .manageSubscriptionsSheet(isPresented: $manage)
        .onDisappear { model.save() }
    }

    @ViewBuilder private var membership: some View {
        switch model.billing.entitlementState {
        case .proLifetime: Text("DETENT PRO (LIFETIME)")
        case .proSubscription(let id, _, _):
            Button(id == AppConstants.ProductID.annual ? "DETENT PRO (ANNUAL)" : "DETENT PRO (MONTHLY)") { manage = true }
        case .free:
            IndustrialKeycapButton(palette: model.palette, selected: true, action: { model.router.upgrade = .settings }) {
                Text("UPGRADE TO DETENT PRO")
            }
        }
    }

    private func testRing() {
        Task {
            do {
                guard try await model.services.scheduler.requestAuthorization() == .authorized else { throw DetentAlarmError.permissionDenied }
                try await model.services.scheduler.scheduleTestRing(inSeconds: 10, descriptor: model.alarm, theme: model.theme)
                status = "Test armed. Lock your iPhone."
            } catch { status = error.localizedDescription }
        }
    }
}
