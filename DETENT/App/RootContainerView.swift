import SwiftUI
import SwiftData

@MainActor struct RootContainerView: View {
    @State private var model: ConsoleViewModel?
    @State private var failure: String?
    @Environment(\.scenePhase) private var phase

    var body: some View {
        Group {
            if let model {
                instrument(model)
                    .preferredColorScheme(model.palette.preferredColorScheme)
                    .modelContainer(model.services.container)
                    .fullScreenCover(isPresented: Binding(get: { model.router.showRitual },
                        set: { if !$0 && model.router.pending == nil { model.router.audition = nil } })) {
                        Group {
                            if let payload = model.router.pending {
                                ActiveDisarmContainerView(model: model, payload: payload, practice: nil).id(payload.alarmID)
                            } else if let check = model.router.wake {
                                WakeCheckOverlayView(model: model, check: check)
                            } else if let practice = model.router.audition {
                                ActiveDisarmContainerView(model: model, payload: nil, practice: practice)
                            } else if let victory = model.router.victory {
                                MorningVictoryView(model: model, victory: victory)
                            }
                        }.interactiveDismissDisabled()
                    }
                    .onOpenURL(perform: model.router.open)
                    .task {
                        await model.services.audio.setSoundFXEnabled(model.prefs.soundFXEnabled)
                        await model.services.audio.prepare()
                    }
                    .onChange(of: phase, initial: true) { _, state in
                        if state == .active { model.services.tactile.prepareIfNeeded(); model.router.observe(model) }
                        else { model.router.suspend(); model.save() }
                    }
            } else if let failure {
                ContentUnavailableView {
                    Label("Storage unavailable", systemImage: "externaldrive.badge.exclamationmark")
                } description: { Text(failure) } actions: { Button("Retry", action: load) }
            } else { ProgressView().task { load() } }
        }
    }

    private func load() {
        do {
            let loaded = try ConsoleViewModel(AppDependencies())
            loaded.router.launchPreview(loaded)
            model = loaded
        }
        catch { failure = error.localizedDescription }
    }

    private func instrument(_ model: ConsoleViewModel) -> some View {
        @Bindable var router = model.router
        return ConsoleView(model: model)
            .onReceive(NotificationCenter.default.publisher(for: .detentDisarm)) { _ in Task { await router.inspect(model) } }
            .onReceive(NotificationCenter.default.publisher(for: .detentToggle)) { _ in model.applyControlChange() }
            .sheet(isPresented: $router.permissionRecovery) {
                VStack(spacing: 18) {
                    HardwareLEDIndicator(isLit: true, color: model.palette.dangerRed)
                    Text("ALARM ACCESS").etched(model.palette)
                    Text("Allow DETENT to ring through Silent Mode and Focus, even when the app is closed.")
                    IndustrialKeycapButton(palette: model.palette, selected: true, action: {
                        router.permissionRecovery = false
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    }) { Text("OPEN SETTINGS → ALARMS") }
                }.padding().presentationDetents([.medium])
            }
            .sheet(item: $router.panel) { panel in
                Group {
                    switch panel {
                    case .config: AlarmConfigSheet(model: model)
                    case .settings: settings(model)
                    case .telemetry: telemetry(model)
                    case .dock:
                        TimelineView(.periodic(from: .now, by: 1)) { time in
                            Text(time.date, style: .time).font(HardwareType.dock).lineLimit(1).minimumScaleFactor(0.3)
                                .foregroundStyle(model.palette.lcdPrimaryDigit)
                                .frame(maxWidth: .infinity, maxHeight: .infinity).background(.black)
                        }
                    case .windDown: mix(model)
                    }
                }
                .presentationDragIndicator(.visible)
                .modifier(PanelMessages(router: router))
            }
            .modifier(PanelMessages(router: router, root: true))
    }

    private func settings(_ model: ConsoleViewModel) -> some View {
        @Bindable var prefs = model.prefs
        return VStack(spacing: 16) {
            Text("HARDWARE CHASSIS").etched(model.palette)
            ForEach(HardwareTheme.allCases) { theme in
                IndustrialKeycapButton(palette: .palette(for: theme), action: { model.applyTheme(theme) }) {
                    Text(theme.displayName)
                }
            }
            Toggle("24-hour clock", isOn: $prefs.use24HourClock)
            Toggle("Mechanical sound FX", isOn: $prefs.soundFXEnabled)
                .onChange(of: prefs.soundFXEnabled) { _, value in
                    Task { await model.services.audio.setSoundFXEnabled(value) }
                }
            Toggle("Haptics", isOn: $prefs.hapticsEnabled)
                .onChange(of: prefs.hapticsEnabled) { _, value in model.services.tactile.isEnabled = value }
            Button("Done") { model.router.panel = nil }
        }.padding(24).background(model.palette.chassisPlate).onDisappear { model.save() }
    }

    private func telemetry(_ model: ConsoleViewModel) -> some View {
        VStack {
            Text("FIRST-RING STREAK").etched(model.palette)
            Text("\(model.streaks.currentStreak) DAYS").font(HardwareType.counter)
            DotMatrixCalendarCanvas(palette: model.palette, cells: model.streaks.ninetyDayGrid) { key in
                guard let log = model.history.first(where: { $0.localDayKey == key }) else { return key }
                return key + String(format: " · %.1fs", log.disarmDurationSeconds)
            }
        }.padding(20)
    }

    private func mix(_ model: ConsoleViewModel) -> some View {
        @Bindable var prefs = model.prefs
        return VStack {
            Text("WIND-DOWN").etched(model.palette)
            HStack {
                BrushedMetalFader(palette: model.palette, title: "BROWN", level: $prefs.windDownBrownLevel) { _ in model.click() }
                BrushedMetalFader(palette: model.palette, title: "RAIN", level: $prefs.windDownRainLevel) { _ in model.click() }
                BrushedMetalFader(palette: model.palette, title: "FAN", level: $prefs.windDownFanLevel) { _ in model.click() }
            }.frame(height: 260)
            Button("PREVIEW · 15S") {
                Task {
                    do { try await model.services.audio.startWindDown(duration: 15, brown: Float(prefs.windDownBrownLevel),
                        rain: Float(prefs.windDownRainLevel), fan: Float(prefs.windDownFanLevel)) }
                    catch { model.router.issue = error.localizedDescription }
                }
            }
        }.padding().onDisappear { Task { await model.services.audio.stopWindDown() } }
    }
}

private struct PanelMessages: ViewModifier {
    @Bindable var router: AppRouter
    var root = false
    func body(content: Content) -> some View {
        let visible = !root || router.panel == nil
        return content
            .alert("DETENT", isPresented: Binding(get: { visible && router.issue != nil },
                set: { if !$0 { router.issue = nil } })) {
                Button("Close") { router.issue = nil }
            } message: { Text(router.issue ?? "") }
            .alert(router.upgrade?.headline ?? "DETENT PRO", isPresented: Binding(
                get: { visible && router.upgrade != nil }, set: { if !$0 { router.upgrade = nil } })) {
                Button("Continue Free") { router.upgrade = nil }
            } message: { Text(router.upgrade?.subheadline ?? "") }
    }
}
