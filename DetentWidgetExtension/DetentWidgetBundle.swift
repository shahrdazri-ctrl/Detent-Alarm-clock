import WidgetKit
import SwiftUI

@main
struct DetentWidgetBundle: WidgetBundle {
    var body: some Widget {
        DetentAlarmLiveActivity()
        NextAlarmSmallWidget()
        NextAlarmStreakMediumWidget()
        LockScreenCircularWidget()
        LockScreenRectangularWidget()
        ArmAlarmControlWidget()
    }
}
