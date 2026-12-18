import SwiftUI
import SwiftData

@MainActor @Observable final class ConsoleViewModel {
    let services: AppDependencies
    let mixer = WindDownViewModel()
    let prefs: UserPreferencesModel
    var slots: [AlarmModel]
    var active: AlarmModel
    var fine = false
    var arming = false
    private var syncing = false
    private var dirty = false
    var previewTheme: HardwareTheme?
    let billing: StoreKitBillingManager
    var simulatedPro: Bool?
    var isPro: Bool {
        get { simulatedPro ?? billing.entitlementState.isPro }
        set { simulatedPro = newValue }
    }
    var gate: EntitlementGate { EntitlementGate(state: isPro ? .proLifetime : .free) }
    var history: [WakeLogSnapshot]
    var hint: String?
    private var persistTask: Task<Void, Never>?
    private var hintTask: Task<Void, Never>?
    var router: AppRouter { services.router }
    var context: ModelContext { services.container.mainContext }
    var alarm: AlarmDescriptor { active.toDescriptor() }
    var theme: HardwareTheme { previewTheme ?? HardwareTheme(rawValue: prefs.selectedThemeRaw) ?? .dieterChalk }
    var palette: HardwareThemePalette { .palette(for: theme) }
    var streaks: StreakSummary {
        AlarmScheduleCalculator.calculateStreaks(entries: history, today: .now, calendar: .current)
    }
    var nextFire: Date? {
        AlarmScheduleCalculator.nextFireDate(hour: active.hour, minute: active.minute,
            weekdayMask: alarm.weekdayMask, after: .now, calendar: .current)
    }

    init(_ services: AppDependencies) throws {
        self.services = services
        let db = services.container.mainContext
        let records = try db.fetch(FetchDescriptor<AlarmModel>(sortBy: [SortDescriptor(\.slotNumber)]))
        guard let first = records.first, let preferences = try db.fetch(FetchDescriptor<UserPreferencesModel>()).first
            else { throw CocoaError(.fileReadCorruptFile) }
        prefs = preferences
        slots = records
        active = first
        history = try db.fetch(FetchDescriptor<WakeLogEntry>()).map { $0.snapshot() }
        billing = StoreKitBillingManager(appGroupStore: services.store)
        if services.testing { simulatedPro = services.arguments.contains(AppConstants.LaunchArgument.proUnlocked) }
        if services.testing { preferences.hasCompletedOnboarding = services.arguments.contains(AppConstants.LaunchArgument.skipOnboarding) }
        if services.testing, let override = services.arguments.first(where: { $0.hasPrefix(AppConstants.LaunchArgument.forceThemePrefix) }) {
            preferences.selectedThemeRaw = String(override.dropFirst(AppConstants.LaunchArgument.forceThemePrefix.count))
        }
        services.tactile.isEnabled = preferences.hapticsEnabled
    }

    func save() {
        persistTask?.cancel()
        do { try context.save(); synchronize() }
        catch { router.issue = error.localizedDescription }
    }

    func changed() {
        active.updatedAt = .now
        persistTask?.cancel()
        persistTask = Task { [weak self] in
            do { try await Task.sleep(for: .milliseconds(250)) } catch { return }
            self?.save()
        }
    }

    func flash(_ text: String) {
        hintTask?.cancel()
        hint = text
        hintTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(1.5)) } catch { return }
            self?.hint = nil
        }
    }

    func step(_ delta: Int, _ velocity: Float) {
        let t = RotaryWheelTracker.applyMinuteDelta(hour: active.hour, minute: active.minute, deltaMinutes: delta)
        active.hour = t.hour
        active.minute = t.minute
        let precision = fine
        services.tactile.playRotaryDetent(velocity: velocity, isFine: precision)
        Task { await services.audio.playRotaryTick(velocity: velocity, isFine: precision) }
        changed()
    }

    func togglePeriod() {
        if prefs.use24HourClock { flash("SPIN DIAL TO SET"); click() }
        else { step(720, 0.35) }
    }

    func click() {
        services.tactile.playRotaryDetent(velocity: 0.5, isFine: true)
        Task { await services.audio.play(.rotaryFineTick) }
    }

    func resistance(_ progress: Float) {
        services.tactile.play(try HapticEventLibrary.armSwitchResistance(progress: progress))
    }

    func setArmed(_ armed: Bool) {
        let target = active
        guard !arming else { return }
        arming = true
        Task {
            defer { arming = false }
            do {
                if armed, try await services.scheduler.requestAuthorization() != .authorized { throw DetentAlarmError.permissionDenied }
                var descriptor = target.toDescriptor()
                descriptor.isEnabled = armed
                if armed {
                    try await services.scheduler.schedulePrimaryAlarm(descriptor, theme: theme)
                    target.lastScheduledSignature = descriptor.configSignature + "|theme:" + theme.rawValue
                } else {
                    try await services.scheduler.cancelAlarm(id: target.id)
                    target.lastScheduledSignature = ""
                }
                target.isEnabled = armed
                target.updatedAt = .now
                feedback(armed)
            } catch DetentAlarmError.permissionDenied { router.permissionRecovery = true }
            catch { router.issue = error.localizedDescription }
        }
    }

    private func feedback(_ armed: Bool) {
        if armed { services.tactile.play(try HapticEventLibrary.armSwitchLockClack()) }
        else { services.tactile.play(try HapticEventLibrary.armSwitchRelease()) }
        Task { await services.audio.play(armed ? .rockerClackUp : .rockerClackDown) }
        changed()
        save()
    }

    func addSlot() {
        guard gate.canAddAlarm(currentAlarmCount: slots.count) else { router.upgrade = .multipleAlarms; return }
        let slot = AlarmModel(slotNumber: (slots.last?.slotNumber ?? 0) + 1)
        slot.hour = 8
        context.insert(slot)
        slots.append(slot)
        active = slot
        save()
        click()
    }

    func removeSlot(_ slot: AlarmModel) {
        guard slot.slotNumber > 1, let first = slots.first else { return }
        if active === slot { active = first }
        slots.removeAll { $0 === slot }
        context.delete(slot)
        save()
    }

    func applyTheme(_ value: HardwareTheme) {
        if !gate.allows(value) { previewTheme = value; router.panel = nil }
        else { previewTheme = nil; prefs.selectedThemeRaw = value.rawValue; save() }
        click()
    }

    func applyControlChange() {
        let snapshot = services.store.loadSnapshot()
        guard let slot = slots.first(where: { $0.id == snapshot.nextAlarmID }),
              snapshot.updatedAt > slot.updatedAt, slot.isEnabled != snapshot.nextAlarmIsArmed else { return }
        slot.isEnabled = snapshot.nextAlarmIsArmed
        slot.updatedAt = snapshot.updatedAt
        save()
    }

    func synchronize() {
        dirty = true
        guard !syncing else { return }
        syncing = true
        Task {
            defer { syncing = false }
            while dirty {
                dirty = false
                if await services.scheduler.authorizationStatus() == .authorized {
                    let previous = Dictionary(slots.map { ($0.id, $0.lastScheduledSignature) },
                                              uniquingKeysWith: { a, _ in a })
                    do {
                        let result = try await services.scheduler.syncAlarms(slots.map { $0.toDescriptor() },
                            previousSignatures: previous, theme: HardwareTheme(rawValue: prefs.selectedThemeRaw) ?? .dieterChalk)
                        for slot in slots { slot.lastScheduledSignature = result[slot.id] ?? "" }
                        try context.save()
                    } catch { router.issue = error.localizedDescription }
                }
                publish()
            }
        }
    }

    func publish() {
        let now = Date()
        let upcoming = slots.filter(\.isEnabled).compactMap { slot -> (AlarmDescriptor, Date)? in
            let value = slot.toDescriptor()
            guard let date = AlarmScheduleCalculator.nextFireDate(hour: value.hour, minute: value.minute,
                weekdayMask: value.weekdayMask, after: now, calendar: .current) else { return nil }
            return (value, date)
        }.min { $0.1 < $1.1 }
        let value = upcoming?.0 ?? alarm
        services.store.saveSnapshot(SharedAlarmSnapshot(recentDays: streaks.ninetyDayGrid.suffix(14).map(\.state), descriptor: value, nextAlarmID: value.id,
            nextAlarmSlotNumber: value.slotNumber, nextAlarmHour: value.hour, nextAlarmMinute: value.minute,
            nextAlarmLabel: value.label, nextAlarmFireDate: upcoming?.1, nextAlarmIsArmed: value.isEnabled,
            nextAlarmDisarmTag: value.disarmType.shortTag, nextAlarmRepeatSummary: value.weekdayMask.summaryLabel,
            currentFirstRingStreak: streaks.currentStreak, activeThemeRaw: prefs.selectedThemeRaw,
            use24HourClock: prefs.use24HourClock, updatedAt: now))
    }
}
