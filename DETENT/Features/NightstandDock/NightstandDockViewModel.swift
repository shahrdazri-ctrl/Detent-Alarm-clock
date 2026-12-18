import SwiftUI

@MainActor @Observable final class NightstandDockViewModel {
    var start: Double?
    var dimVisible = false
    var controls = true
    private var hide: Task<Void, Never>?

    static func offset(at date: Date) -> CGSize {
        let step = floor(date.timeIntervalSinceReferenceDate / 60).truncatingRemainder(dividingBy: 12)
        let angle = step * Double.pi / 6
        return CGSize(width: 6 * cos(angle), height: 4 * sin(angle))
    }

    func show() {
        controls = true
        hide?.cancel()
        hide = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(4)) } catch { return }
            self?.controls = false
            self?.dimVisible = false
        }
    }

    func change(_ prefs: UserPreferencesModel, translation: CGFloat, height: CGFloat) {
        if start == nil { start = prefs.nightstandDimLevel }
        prefs.nightstandDimLevel = max(0.10, min(1, (start ?? 1) - Double(translation / max(height, 1))))
        dimVisible = true
        show()
    }
}
