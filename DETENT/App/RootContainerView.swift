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
                Group {
                    if model.prefs.hasCompletedOnboarding { instrument(model) }
                    else { OnboardingFlowView(model: model) }
                }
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
                    .onOpenURL { url in model.router.open(url); Task { await model.router.inspect(model) } }
                    .task { await model.billing.refreshEntitlements() }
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
                // The full-screen store owns the visible surface while open.
                // Keep alarm observation and presentation outside this branch.
                if sheet.wrappedValue == nil, !router.showRitual, let context = router.upgrade {
                    UpgradeScreen(model: model, context: context)
                } else if router.panel == .dock {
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
                    case .settings: SettingsView(model: model)
                    case .telemetry: TelemetryView(model: model)
                    case .dock: NightstandDockView(model: model)
                    case .windDown: WindDownDrawerView(model: model)
                    }
                }
                .presentationDragIndicator(.visible)
                .modifier(PanelMessages(model: model, router: router))
            }
            .modifier(PanelMessages(model: model, router: router, root: true))
    }


}

private struct PanelMessages: ViewModifier {
    let model: ConsoleViewModel
    @Bindable var router: AppRouter
    var root = false
    func body(content: Content) -> some View {
        let visible = !root || router.panel == nil || router.panel == .windDown || router.panel == .dock
        let coverSheet = !root && !router.showRitual && router.upgrade != nil
        return content
            .alert("DETENT", isPresented: Binding(get: { visible && router.issue != nil },
                set: { if !$0 { router.issue = nil } })) {
                Button("Close") { router.issue = nil }
            } message: { Text(router.issue ?? "") }
            // Preserve the editor's local state when upgrading from a sheet.
            .accessibilityHidden(coverSheet)
            .allowsHitTesting(!coverSheet)
            .overlay {
                if coverSheet, let context = router.upgrade {
                    UpgradeScreen(model: model, context: context)
                }
            }
    }
}

private struct UpgradeScreen: View {
    let model: ConsoleViewModel
    let context: PaywallTriggerContext

    var body: some View {
        PaywallView(palette: model.palette, context: context, billing: model.billing,
            onDismiss: { model.router.upgrade = nil }, onUnlocked: {
                if let theme = model.previewTheme { model.applyTheme(theme) }
                model.router.upgrade = nil
            })
    }
}
