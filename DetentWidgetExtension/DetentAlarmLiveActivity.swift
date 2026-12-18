import ActivityKit
import AlarmKit
import SwiftUI
import WidgetKit
import AppIntents

struct DetentAlarmLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AlarmAttributes<DetentAlarmMetadata>.self) { context in
            ActivityFace(context: context)
        } dynamicIsland: { context in
            let meta = context.attributes.metadata
            let palette = HardwareThemePalette.palette(for: meta?.theme ?? .fieldAmber)

            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(palette.hardwareAccent)
                            .frame(width: 7, height: 7)
                        Text((meta?.label ?? "DETENT").uppercased())
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.lcdPrimaryDigit)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    ActivityTime(context: context)
                        .font(.system(size: 22, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(palette.hardwareAccent)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text("RITUAL: \(meta?.disarmType.displayName ?? "SAFE-CRACKER")")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(palette.lcdSecondaryText)
                        Spacer()
                        DisarmAction(context: context)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(palette.hardwareAccent))
                    }
                    .padding(.top, 4)
                }
            } compactLeading: {
                Image(systemName: "dial.high.fill")
                    .foregroundStyle(palette.hardwareAccent)
            } compactTrailing: {
                ActivityTime(context: context)
                    .font(.system(size: 12, weight: .bold, design: .monospaced).monospacedDigit())
                    .foregroundStyle(palette.lcdPrimaryDigit)
            } minimal: {
                Image(systemName: "dial.high.fill")
                    .foregroundStyle(palette.hardwareAccent)
            }
        }
    }
}

private typealias DetentContext = ActivityViewContext<AlarmAttributes<DetentAlarmMetadata>>

private struct ActivityFace: View {
    let context: DetentContext
    @Environment(\.showsWidgetContainerBackground) var background
    @Environment(\.widgetRenderingMode) var rendering
    var body: some View {
        let meta = context.attributes.metadata
        let standby = !background || rendering != .fullColor
        let palette = HardwareThemePalette.palette(for: standby ? .fieldAmber : (meta?.theme ?? .fieldAmber))
            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(palette.hardwareAccent)
                            .frame(width: 8, height: 8)
                        Text("DETENT // \((meta?.label ?? "WAKE").uppercased())")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .kerning(1.3)
                            .foregroundStyle(palette.lcdSecondaryText)
                    }

                    ActivityTime(context: context)
                        .font(.system(size: 42, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(palette.lcdPrimaryDigit)

                    Text("DISARM: \((meta?.disarmType.displayName ?? "SAFE-CRACKER"))")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .kerning(1.1)
                        .foregroundStyle(palette.hardwareAccent)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 6) {
                    DisarmAction(context: context)
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(palette.hardwareAccent)
                    Text(meta?.isWakeCheckBackup == true ? "WAKE CHECK" : "ALARMKIT")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(palette.lcdSecondaryText)
                }
            }
            .padding(16)
            .activityBackgroundTint(standby ? .black : palette.lcdCavity)
            .activitySystemActionForegroundColor(palette.hardwareAccent)

    }
}

private struct ActivityTime: View {
    let context: DetentContext
    var body: some View {
        if case .countdown(let countdown) = context.state.mode {
            Text(timerInterval: Date.distantPast...countdown.fireDate, countsDown: true)
        } else {
            Text(context.attributes.metadata?.formatted24hTime ?? "07:00")
        }
    }
}

private struct DisarmAction: View {
    let context: DetentContext
    var body: some View {
        if case .alert = context.state.mode, let meta = context.attributes.metadata {
            Button(intent: OpenDisarmIntent(alarmIDString: meta.alarmID.uuidString, toneRaw: meta.toneRaw)) {
                Label("DISARM", systemImage: "dial.high.fill").font(.caption.bold())
            }
        } else {
            Image(systemName: "dial.high.fill")
        }
    }
}
