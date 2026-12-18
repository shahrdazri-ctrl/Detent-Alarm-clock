import SwiftUI

struct ConsoleMetrics {
    let inset: CGFloat
    let diameter: CGFloat
    let gap: CGFloat
    let padding: CGFloat
    let screen: CGFloat
    let height: CGFloat

    init(_ size: CGSize, banner: Bool = false) {
        inset = size.width >= 393 ? 20 : 16
        let available = size.height - (banner ? 54 : 0)
        padding = available < 680 ? 4 : 14
        screen = available < 680 ? 136 : min(176, available * 0.215)
        // Header, wheel channel, repeat keys, config keys and footer.
        let fixed = 46 + 14 + 68 + 68 + 48 + screen + 2 * padding
        diameter = min(264, size.width - 2 * inset - 96, max(208, available - fixed - 50))
        gap = max(10, (available - fixed - diameter) / 5)
        height = fixed + diameter + 5 * gap + (banner ? 54 : 0)
    }
}

@MainActor struct ConsoleView: View {
    let model: ConsoleViewModel
    private var p: HardwareThemePalette { model.palette }
    private var router: AppRouter { model.router }

    var body: some View {
        GeometryReader { geo in
            let banner = model.previewTheme != nil || model.gate.banner(
                streak: model.streaks.currentStreak, dismissed: model.prefs.hasDismissedDayThreeBanner)
            let m = ConsoleMetrics(geo.size, banner: banner)
            let content = VStack(spacing: 0) {
                VStack(spacing: m.gap) {
                    header.frame(height: 46)
                    RecessedLCDDisplay(palette: p, hour: model.active.hour, minute: model.active.minute,
                        use24HourClock: model.prefs.use24HourClock, isArmed: model.active.isEnabled,
                        alarmLabel: model.active.label, nextFireDate: model.nextFire, instruction: model.hint,
                        onTapTime: model.togglePeriod, onTapLabel: { router.configure(.tone) })
                        .frame(height: m.screen)
                    deck(m).frame(height: m.diameter + 14)
                    weekdays.frame(height: 68)
                    configuration.frame(height: 68)
                    HStack(spacing: 10) {
                        AlarmSlotRailView(model: model)
                        windDown
                    }.frame(height: 48)
                }
                if let theme = model.previewTheme {
                    ProPreviewBanner(theme: theme, unlock: { router.upgrade = .proTheme(theme) },
                                     reset: { model.previewTheme = nil }).frame(height: 54, alignment: .bottom)
                } else if banner {
                    DayThreeStreakBanner(model: model).frame(height: 54, alignment: .bottom)
                }
            }
            .padding(.horizontal, m.inset).padding(.vertical, m.padding)
            .frame(maxWidth: 500).frame(maxWidth: .infinity)
            if m.height > geo.size.height + 0.5 {
                ScrollView { content }
            } else { content }
        }
        .background(HardwareChassisBackground(palette: p))
        .foregroundStyle(p.primaryInk)
    }

    private var windDown: some View {
        Button { router.panel = .windDown } label: {
            HStack(spacing: 6) {
                Image(systemName: "moon.stars.fill").foregroundStyle(p.hardwareAccent)
                if model.mixer.running {
                    TimelineView(.periodic(from: .now, by: 1)) { tick in
                        let seconds = model.mixer.remaining(at: tick.date)
                        Text(model.mixer.preview ? "PREVIEW \(seconds)S" : "\((seconds + 59) / 60)M LEFT")
                    }
                } else { Text("WIND DOWN") }
            }
            .font(.system(size: 12, weight: .bold, design: .monospaced))
            .lineLimit(1).minimumScaleFactor(0.75)
            .frame(width: 122, height: 44)
            .foregroundStyle(p.lcdPrimaryDigit)
            .background(p.lcdCavity, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("console_winddown_button")
    }

    private var header: some View {
        HStack(spacing: 7) {
            VStack(alignment: .leading, spacing: 2) {
                DetentMark(palette: p)
                Text(model.theme.modelCode)
                    .font(HardwareType.label).tracking(1.4).foregroundStyle(p.secondaryInk)
                    .accessibilityIdentifier("console.identity")
            }
            .lineLimit(1).minimumScaleFactor(0.68)
            Spacer(minLength: 0)
            headerButton("dock", "Nightstand", .dock) { Image(systemName: "bed.double.fill") }
            headerButton("telemetry", "Wake history", .telemetry) {
                Image(systemName: "chart.bar.fill")
                    .overlay(alignment: .topTrailing) {
                        if model.streaks.currentStreak > 0 {
                            HardwareLEDIndicator(isLit: true, color: p.accentSecondary).offset(x: 7, y: -4)
                        }
                    }
            }
            headerButton("settings", "Settings", .settings) { Image(systemName: "slider.horizontal.3") }
        }
    }

    private func headerButton<Content: View>(_ id: String, _ title: String, _ panel: AppRouter.Panel,
                                            @ViewBuilder content: () -> Content) -> some View {
        Button { router.panel = panel; model.click() } label: {
            content().font(.system(size: 16, weight: .semibold))
                .frame(width: 41, height: 39)
                .background(KeySurface(palette: p, radius: 20))
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityLabel(title).accessibilityIdentifier("console_\(id)_button")
    }

    private func deck(_ metrics: ConsoleMetrics) -> some View {
        HStack(spacing: 18) {
            KnurledRotaryWheel(palette: p, diameter: metrics.diameter, isFineMode: model.fine,
                onToggleFineMode: { model.fine.toggle(); model.click() }, onStepDelta: model.step)
                .accessibilityValue(AlarmReadout.time(hour: model.active.hour, minute: model.active.minute,
                                                     use24HourClock: model.prefs.use24HourClock))
            VStack(spacing: 19) {
                HardwareRockerSwitch(palette: p, isArmed: model.active.isEnabled,
                    onResistanceDrag: model.resistance, onToggleArmed: model.setArmed)
                    .disabled(model.arming)
                if metrics.diameter >= 224 { MachinedSpeakerGrille(rows: 4, cols: 8) }
            }
        }
    }

    private var weekdays: some View {
        VStack(spacing: 8) {
            HStack {
                Text("REPEAT").etched(p)
                Spacer()
                Text(model.alarm.weekdayMask.summaryLabel)
                    .font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(1)
                    .lineLimit(1).minimumScaleFactor(0.75)
            }
            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { i in
                    let day = WeekdayMask.displayOrder[i]
                    let enabled = model.alarm.weekdayMask.contains(day.mask)
                    IndustrialKeycapButton(palette: p, selected: enabled, action: {
                        model.active.weekdayMaskRaw ^= day.mask.rawValue
                        model.changed()
                        model.click()
                    }) {
                        Text(day.letter).font(.system(size: 16, weight: .bold, design: .rounded))
                    }
                    .accessibilityLabel(day.short).accessibilityValue(enabled ? "On" : "Off")
                    .accessibilityIdentifier("weekday_" + day.short)
                }
            }
        }
    }

    private var configuration: some View {
        let a = model.alarm
        return HStack(spacing: 8) {
            tile(.tone, "waveform", a.tone.displayName)
            tile(.disarm, "lock.fill", a.disarmType.displayName)
            tile(.failsafe, a.wakeCheckEnabled ? "checkmark.shield.fill" : "zzz", a.snoozeMode.displayName)
        }
    }

    private func tile(_ tab: ConfigTab, _ symbol: String, _ value: String) -> some View {
        IndustrialKeycapButton(palette: p, action: { router.configure(tab); model.click() }) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 5) {
                    Image(systemName: symbol).font(.system(size: 14, weight: .bold))
                    Text(tab.rawValue).font(HardwareType.label).foregroundStyle(p.secondaryInk)
                }
                Text(value).font(.system(size: 12, weight: .bold, design: .monospaced))
            }
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
        }
        .accessibilityHint(tab == .failsafe ? "Snooze and wake check" : "Configure " + tab.rawValue)
        .accessibilityIdentifier("console_config_" + tab.rawValue.lowercased())
    }
}
