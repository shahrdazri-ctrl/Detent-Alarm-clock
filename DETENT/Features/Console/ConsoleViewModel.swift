import SwiftUI
import SwiftData

@MainActor @Observable final class ConsoleViewModel {
    let services: AppDependencies
    let prefs: UserPreferencesModel
    var slots: [AlarmModel]
    var active: AlarmModel
    var fine = false
    var previewTheme: HardwareTheme?
    var isPro: Bool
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
        isPro = services.testing && services.arguments.contains(AppConstants.LaunchArgument.proUnlocked)
        if services.testing, let override = services.arguments.first(where: { $0.hasPrefix(AppConstants.LaunchArgument.forceThemePrefix) }) {
            preferences.selectedThemeRaw = String(override.dropFirst(AppConstants.LaunchArgument.forceThemePrefix.count))
        }
        services.tactile.isEnabled = preferences.hapticsEnabled
    }

    func save() {
        persistTask?.cancel()
        do { try context.save() }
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
        guard services.testing || !armed else {
            router.issue = "Alarm scheduling is unavailable. This alarm is off."
            return
        }
        active.isEnabled = armed
        if armed { services.tactile.play(try HapticEventLibrary.armSwitchLockClack()) }
        else { services.tactile.play(try HapticEventLibrary.armSwitchRelease()) }
        Task { await services.audio.play(armed ? .rockerClackUp : .rockerClackDown) }
        changed()
        save()
    }

    func addSlot() {
        guard isPro else { router.upgrade = .multipleAlarms; return }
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
        if value.isPro && !isPro { previewTheme = value; router.panel = nil }
        else { previewTheme = nil; prefs.selectedThemeRaw = value.rawValue; save() }
        click()
    }
}
