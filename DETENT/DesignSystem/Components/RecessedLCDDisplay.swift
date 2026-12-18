import SwiftUI

public struct RecessedLCDDisplay: View {
    public let palette: HardwareThemePalette
    public let hour: Int
    public let minute: Int
    public let use24HourClock: Bool
    public let isArmed: Bool
    public let alarmLabel: String
    public let toneDisplayName: String
    public let disarmShortTag: String
    public let nextFireDate: Date?
    public let onTapTime: () -> Void
    public let onTapLabel: () -> Void

    public init(
        palette: HardwareThemePalette,
        hour: Int,
        minute: Int,
        use24HourClock: Bool,
        isArmed: Bool,
        alarmLabel: String,
        toneDisplayName: String,
        disarmShortTag: String,
        nextFireDate: Date?,
        onTapTime: @escaping () -> Void,
        onTapLabel: @escaping () -> Void
    ) {
        self.palette = palette
        self.hour = hour
        self.minute = minute
        self.use24HourClock = use24HourClock
        self.isArmed = isArmed
        self.alarmLabel = alarmLabel
        self.toneDisplayName = toneDisplayName
        self.disarmShortTag = disarmShortTag
        self.nextFireDate = nextFireDate
        self.onTapTime = onTapTime
        self.onTapLabel = onTapLabel
    }

    private var formattedDigits: String {
        if use24HourClock {
            return String(format: "%02d:%02d", hour, minute)
        }
        let h12 = (hour % 12 == 0) ? 12 : (hour % 12)
        return String(format: "%02d:%02d", h12, minute)
    }

    private var periodText: String {
        hour >= 12 ? "PM" : "AM"
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 15)) { timeline in
            let statusLine: String = {
                if isArmed, let fire = nextFireDate {
                    return "ARMED · \(AlarmScheduleCalculator.countdownString(until: fire, from: timeline.date))"
                }
                return "STANDBY · FLIP SWITCH TO ARM"
            }()

            VStack(spacing: 6) {
                // Top LCD Telemetry Row
                HStack(spacing: 6) {
                    HardwareLEDIndicator(isLit: isArmed, color: palette.hardwareAccent)
                    Text(statusLine)
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .kerning(1.2)
                        .foregroundStyle(isArmed ? palette.lcdPrimaryDigit : palette.lcdSecondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Spacer(minLength: 4)

                    Text(disarmShortTag)
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .kerning(1.1)
                        .foregroundStyle(palette.lcdSecondaryText)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .strokeBorder(palette.lcdSecondaryText.opacity(0.4), lineWidth: 1)
                        )
                }

                // Hero Recessed Tabular Digits + Ghost Matrix Underneath
                Button(action: onTapTime) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        ZStack(alignment: .leading) {
                            Text("88:88")
                                .font(.system(size: 66, weight: .semibold, design: .rounded).monospacedDigit())
                                .foregroundStyle(palette.lcdGhostDigit)
                                .accessibilityHidden(true)

                            Text(formattedDigits)
                                .font(.system(size: 66, weight: .semibold, design: .rounded).monospacedDigit())
                                .foregroundStyle(palette.lcdPrimaryDigit)
                                .shadow(
                                    color: palette.theme == .fieldAmber ? palette.lcdPrimaryDigit.opacity(0.45) : .clear,
                                    radius: 8
                                )
                        }
                        .lineLimit(1)
                        .minimumScaleFactor(0.68)

                        if !use24HourClock {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("AM")
                                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                                    .foregroundStyle(periodText == "AM" ? palette.hardwareAccent : palette.lcdGhostDigit)
                                Text("PM")
                                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                                    .foregroundStyle(periodText == "PM" ? palette.hardwareAccent : palette.lcdGhostDigit)
                            }
                        }

                        Spacer(minLength: 0)
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Alarm time \(formattedDigits) \(use24HourClock ? "" : periodText)")
                .accessibilityIdentifier("console_lcd_time")

                // Bottom LCD Metadata Row
                HStack {
                    Button(action: onTapLabel) {
                        Text(alarmLabel.uppercased())
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .kerning(1.4)
                            .foregroundStyle(palette.lcdSecondaryText)
                    }
                    .buttonStyle(.plain)

                    Spacer()

                    Text(toneDisplayName)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .kerning(1.2)
                        .foregroundStyle(palette.lcdSecondaryText)
                }
            }
            .padding(.horizontal, 18)
            .frame(height: 124)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(palette.lcdCavity)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [palette.cavityShadow, palette.cavityHighlight],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 2
                    )
            )
            .modifier(RecessedLCDModifier(palette: palette))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}
