import SwiftUI

struct ConsoleMetrics {
    let inset: CGFloat
    let diameter: CGFloat
    let gap: CGFloat
    let padding: CGFloat
    init(_ size: CGSize) {
        inset = size.width >= 393 ? 20 : 16
        padding = size.height < 650 ? 4 : 14
        let room = size.height - 348 - padding * 2 - 14
        diameter = min(248, size.width - 2 * inset - 102, max(160, room - 18))
        gap = max(0, (room - diameter) / 6)
    }
}

@MainActor struct ConsoleView: View {
    let model: ConsoleViewModel
    private var p: HardwareThemePalette { model.palette }
    private var router: AppRouter { model.router }

    var body: some View {
        GeometryReader { geo in
            let m = ConsoleMetrics(geo.size)
            VStack(spacing: m.gap) {
                lip.frame(height: 26)
                header.frame(height: 44)
                RecessedLCDDisplay(palette: p, hour: model.active.hour, minute: model.active.minute,
                    use24HourClock: model.prefs.use24HourClock, isArmed: model.active.isEnabled,
                    alarmLabel: model.hint ?? model.active.label, toneDisplayName: model.alarm.tone.displayName,
                    disarmShortTag: model.alarm.disarmType.shortTag, nextFireDate: model.nextFire,
                    onTapTime: model.togglePeriod, onTapLabel: { router.configure(.tone) })
                    .frame(height: 124)
                deck(m).frame(height: m.diameter + 14)
                weekdays.frame(height: 44)
                configuration.frame(height: 56)
                AlarmSlotRailView(model: model).frame(height: 54)
            }
            .padding(.horizontal, m.inset)
            .padding(.vertical, m.padding)
            .frame(width: geo.size.width, height: geo.size.height)
            .background(HardwareChassisBackground(palette: p))
            .overlay(alignment: .bottom) {
                if let theme = model.previewTheme {
                    ProPreviewBanner(theme: theme, unlock: { router.upgrade = .proTheme(theme) },
                                     reset: { model.previewTheme = nil })
                } else if !model.isPro && !model.prefs.hasDismissedDayThreeBanner &&
                            model.streaks.currentStreak >= AppConstants.dayThreeUpgradeBannerStreak {
                    DayThreeStreakBanner(model: model)
                }
            }
        }.foregroundStyle(p.primaryInk)
    }

    private var lip: some View {
        Button { router.panel = .windDown } label: {
            HStack {
                Capsule().fill(p.cavityShadow).frame(width: 38, height: 4)
                if model.mixer.running {
                    HardwareLEDIndicator(isLit: true, color: p.accentSecondary)
                    TimelineView(.periodic(from: .now, by: 1)) { tick in
                        let seconds = model.mixer.remaining(at: tick.date)
                        Text(model.mixer.preview ? "LIVE PREVIEW · \(seconds)S" : "WIND-DOWN · \((seconds + 59) / 60)M LEFT").etched(p)
                    }
                } else { Text("WIND-DOWN").etched(p) }
                Capsule().fill(p.cavityShadow).frame(width: 38, height: 4)
            }.frame(maxWidth: .infinity, minHeight: 26).contentShape(Rectangle())
        }.buttonStyle(.plain)
        .simultaneousGesture(DragGesture().onEnded { value in
            if value.translation.height > 42 { router.panel = .windDown }
        })
        .accessibilityIdentifier("console_winddown_button")
    }

    private var header: some View {
        HStack(spacing: 6) {
            MachinedSpeakerGrille()
            Text("DETENT // " + model.theme.modelCode).etched(p).lineLimit(1).minimumScaleFactor(0.65)
                .accessibilityIdentifier("console.identity")
            Spacer(minLength: 0)
            headerButton("dock", "Nightstand", .dock) { Image(systemName: "bed.double.fill") }
            headerButton("telemetry", "Wake history", .telemetry) {
                HStack(spacing: 4) {
                    HardwareLEDIndicator(isLit: model.streaks.currentStreak > 0, color: p.accentSecondary)
                    Text("\(model.streaks.currentStreak)D").font(HardwareType.label)
                }
            }
            headerButton("settings", "Settings", .settings) { Image(systemName: "slider.horizontal.3") }
        }
    }

    private func headerButton<Content: View>(_ id: String, _ title: String, _ panel: AppRouter.Panel,
                                            @ViewBuilder content: () -> Content) -> some View {
        Button { router.panel = panel; model.click() } label: {
            content().font(.system(size: 15, weight: .semibold))
                .frame(minWidth: 44, minHeight: 34)
                .background(p.chassisBase.gradient, in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(p.chassisBorder))
                .frame(minHeight: 44).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityLabel(title).accessibilityIdentifier("console_\(id)_button")
    }

    private func deck(_ metrics: ConsoleMetrics) -> some View {
        HStack(spacing: 18) {
            KnurledRotaryWheel(palette: p, diameter: metrics.diameter, isFineMode: model.fine,
                onToggleFineMode: { model.fine.toggle(); model.click() }, onStepDelta: model.step)
                .accessibilityValue(String(format: "%02d:%02d", model.active.hour, model.active.minute))
            HardwareRockerSwitch(palette: p, isArmed: model.active.isEnabled,
                onResistanceDrag: model.resistance, onToggleArmed: model.setArmed)
        }
    }

    private var weekdays: some View {
        HStack(spacing: 5) {
            ForEach(0..<7, id: \.self) { i in
                let day = WeekdayMask.displayOrder[i]
                let enabled = model.alarm.weekdayMask.contains(day.mask)
                IndustrialKeycapButton(palette: p, action: {
                    model.active.weekdayMaskRaw ^= day.mask.rawValue
                    model.changed()
                    model.click()
                }) {
                    Text(day.letter).font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundStyle(enabled ? p.primaryInk : p.secondaryInk)
                }.overlay(alignment: .top) {
                    Capsule().fill(enabled ? p.hardwareAccent : p.cavityShadow.opacity(0.42))
                        .frame(width: 16, height: 4).padding(.top, 5)
                        .shadow(color: enabled ? p.hardwareAccent.opacity(0.45) : .clear, radius: 3)
                        .allowsHitTesting(false)
                }.offset(y: enabled ? 1.5 : 0)
                .accessibilityLabel(day.short).accessibilityValue(enabled ? "On" : "Off")
                .accessibilityIdentifier("weekday_" + day.short)
            }
        }
    }

    private var configuration: some View {
        let a = model.alarm
        return HStack(spacing: 6) {
            tile(.tone, a.tone.displayName, a.weekdayMask.summaryLabel)
            tile(.disarm, a.disarmType.displayName, a.difficulty.displayName)
            tile(.failsafe, a.snoozeMode.displayName, a.wakeCheckEnabled ? "5M CHECK ON" : "5M CHECK OFF")
        }
    }

    private func tile(_ tab: ConfigTab, _ value: String, _ detail: String) -> some View {
        Button { router.configure(tab); model.click() } label: {
            VStack(alignment: .leading, spacing: 3) {
                Text(tab.rawValue).etched(p)
                Text(value).font(HardwareType.label)
                Text(detail).font(.system(size: 9, design: .monospaced)).foregroundStyle(p.secondaryInk)
            }.lineLimit(1).minimumScaleFactor(0.6).padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                .background(p.chassisBase, in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(p.chassisBorder))
        }.buttonStyle(.plain).accessibilityIdentifier("console_config_" + tab.rawValue.lowercased())
    }
}
