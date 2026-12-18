import SwiftUI
import UIKit

public struct MultiTouchIgnitionOverlay: UIViewRepresentable {
    public let onPadsChanged: @MainActor (Bool, Bool) -> Void

    public init(onPadsChanged: @escaping @MainActor (Bool, Bool) -> Void) {
        self.onPadsChanged = onPadsChanged
    }

    public func makeUIView(context: Context) -> MultiTouchIgnitionUIView {
        let view = MultiTouchIgnitionUIView()
        view.backgroundColor = .clear
        view.isMultipleTouchEnabled = true
        view.onPadsChanged = onPadsChanged
        return view
    }

    public func updateUIView(_ uiView: MultiTouchIgnitionUIView, context: Context) {
        uiView.onPadsChanged = onPadsChanged
    }
}

public final class MultiTouchIgnitionUIView: UIView {
    var onPadsChanged: (@MainActor (Bool, Bool) -> Void)?
    private var activeTouches: Set<UITouch> = []

    public override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        activeTouches.formUnion(touches)
        evaluatePads()
    }

    public override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        evaluatePads()
    }

    public override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        activeTouches.subtract(touches)
        evaluatePads()
    }

    public override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        activeTouches.subtract(touches)
        evaluatePads()
    }

    private func evaluatePads() {
        let midX = bounds.midX
        var leftHit = false
        var rightHit = false
        for touch in activeTouches {
            let pt = touch.location(in: self)
            guard bounds.contains(pt) else { continue }
            if pt.x < midX - 12 {
                leftHit = true
            } else if pt.x > midX + 12 {
                rightHit = true
            }
        }
        onPadsChanged?(leftHit, rightHit)
    }
}
