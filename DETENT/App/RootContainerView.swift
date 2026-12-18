import SwiftUI
import SwiftData

@MainActor struct RootContainerView: View {
    @Environment(\.accessibilityReduceMotion) private var reduced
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
        let sheet = Binding<AppRouter.Panel?>(get: {
            switch router.panel {
            case .settings, .telemetry, .config: return router.panel
            default: return nil
            }
        }, set: { router.panel = $0 })
        return GeometryReader { geo in
            ZStack(alignment: .top) {
                if router.panel == .dock {
                    NightstandDockView(model: model).transition(.opacity)
                } else {
                    ConsoleView(model: model).transition(.opacity)
                    if router.panel == .windDown {
                        Color.black.opacity(0.34).ignoresSafeArea().onTapGesture { router.panel = nil }
                        WindDownDrawerView(model: model)
                            .transition(reduced ? .opacity : .move(edge: .top))
                    }
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .top)
            .animation(reduced ? .easeInOut(duration: 0.16) : .spring(response: 0.36, dampingFraction: 0.84), value: router.panel)
            .onChange(of: geo.size.width > geo.size.height, initial: true) { _, landscape in
                if landscape && model.prefs.autoLandscapeDockEnabled && router.panel == nil && !router.showRitual {
                    router.landscapeDock = true
                    router.panel = .dock
                } else if !landscape && router.landscapeDock {
                    router.landscapeDock = false
                    if router.panel == .dock { router.panel = nil }
                }
            }
        }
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
            .sheet(item: sheet) { panel in
                Group {
                    switch panel {
                    case .config: AlarmConfigSheet(model: model)
                    case .settings: settings(model)
                    case .telemetry: telemetry(model)
                    case .dock: NightstandDockView(model: model)
                    case .windDown: WindDownDrawerView(model: model)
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
            Toggle("Automatic landscape dock", isOn: $prefs.autoLandscapeDockEnabled)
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


}

private struct PanelMessages: ViewModifier {
    @Bindable var router: AppRouter
    var root = false
    func body(content: Content) -> some View {
        let visible = !root || router.panel == nil || router.panel == .windDown || router.panel == .dock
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
