import SwiftUI
import WidgetKit
import AppIntents

struct ArmAlarmControlWidget: ControlWidget {
    struct Provider: ControlValueProvider {
        var previewValue: SharedAlarmSnapshot { SharedAlarmSnapshot() }
        func currentValue() async throws -> SharedAlarmSnapshot { AppGroupStore.shared.loadSnapshot() }
    }

    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.detentapp.detent.arm", provider: Provider()) { snapshot in
            ControlWidgetToggle("DETENT Alarm", isOn: snapshot.nextAlarmIsArmed, action: ToggleNextAlarmControlIntent()) { armed in
                Label(armed ? snapshot.time + " ARMED" : "STANDBY",
                      systemImage: armed ? "alarm.waves.left.and.right.fill" : "alarm")
            }
        }.displayName("DETENT Alarm").description("Arm or turn off your next alarm.")
    }
}
