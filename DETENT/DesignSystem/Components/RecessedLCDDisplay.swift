import SwiftUI

struct RecessedLCDDisplay: View {
    let palette: HardwareThemePalette
    let hour: Int
    let minute: Int
    let use24HourClock: Bool
    let isArmed: Bool
    let alarmLabel: String
    let nextFireDate: Date?
    var instruction: String?
    let onTapTime: () -> Void
    var onTapLabel: (() -> Void)?

    private var label: some View {
        HStack(spacing: 7) {
            Image(systemName: isArmed ? "alarm.fill" : "alarm").foregroundStyle(palette.hardwareAccent)
            Text(alarmLabel.uppercased()).tracking(1.2)
            if onTapLabel != nil { Image(systemName: "chevron.right").imageScale(.small) }
        }
        .font(.system(size: 12, weight: .bold, design: .monospaced))
        .frame(height: 44).contentShape(Rectangle())
    }

    var body: some View {
        GeometryReader { geo in
            let inset: CGFloat = geo.size.width < 345 ? 15 : 19
            let width = geo.size.width * 0.61
            ZStack(alignment: .leading) {
                Horizon(palette: palette, hour: hour, minute: minute)
                    .frame(width: geo.size.width * 0.5)
                    .mask(LinearGradient(colors: [.clear, .white, .white], startPoint: .leading, endPoint: .trailing))
                    .frame(maxWidth: .infinity, alignment: .trailing)
                VStack(alignment: .leading, spacing: 0) {
                    if let onTapLabel {
                        Button(action: onTapLabel) { label }
                            .accessibilityHint("Edit alarm label and sound")
                    } else { label }

                    Button(action: onTapTime) {
                        SegmentClock(hour: hour, minute: minute, use24HourClock: use24HourClock,
                                     ink: palette.lcdPrimaryDigit, accent: palette.hardwareAccent)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .accessibilityLabel("Alarm time " + AlarmReadout.time(hour: hour, minute: minute, use24HourClock: use24HourClock))
                    .accessibilityHint(use24HourClock ? "Turn the dial to change time" : "Switch AM or PM")
                    .accessibilityIdentifier("console_lcd_time")
                    status.frame(height: 40)
                }
                .buttonStyle(.plain).lineLimit(1).minimumScaleFactor(0.72)
                .frame(width: width, alignment: .leading)
                .padding(.leading, inset)
            }
            .foregroundStyle(palette.lcdPrimaryDigit)
            .background(palette.lcdCavity)
            .modifier(RecessedLCDModifier(palette: palette))
            .clipShape(RoundedRectangle(cornerRadius: 21))
            .overlay {
                RoundedRectangle(cornerRadius: 21)
                    .strokeBorder(LinearGradient(colors: [.black, .white.opacity(0.24)], startPoint: .top, endPoint: .bottom), lineWidth: 2)
            }
            .padding(3)
            .background(RoundedRectangle(cornerRadius: 24).fill(
                LinearGradient(colors: [palette.cavityShadow, palette.cavityHighlight], startPoint: .top, endPoint: .bottom)))
        }
    }

    private var status: some View {
        TimelineView(.periodic(from: .now, by: 15)) { tick in
            HStack(spacing: 7) {
                HardwareLEDIndicator(isLit: isArmed, color: palette.hardwareAccent)
                if let instruction {
                    Text(instruction)
                } else if isArmed, let fire = nextFireDate {
                    Text(AlarmScheduleCalculator.countdownString(until: fire, from: tick.date))
                } else {
                    Text(isArmed ? "ARMED" : "OFF  /  SWITCH UP TO ARM")
                }
            }
            .font(.system(size: 11, weight: .bold, design: .monospaced)).tracking(0.6)
            .foregroundStyle(isArmed ? palette.lcdPrimaryDigit : palette.lcdSecondaryText)
        }
    }
}
