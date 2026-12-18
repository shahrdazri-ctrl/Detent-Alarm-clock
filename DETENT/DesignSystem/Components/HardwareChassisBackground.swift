import SwiftUI

struct HardwareGrainModifier: ViewModifier {
    let palette: HardwareThemePalette
    @Environment(\.accessibilityReduceTransparency) private var simple
    func body(content: Content) -> some View {
        #if !WIDGET_EXTENSION
        if !simple {
            content.colorEffect(ShaderLibrary.anodizedGrain(
                .float(palette.metalGrainIntensity), .float(palette.directionalBrushStrength)))
        } else {
            content.overlay(LinearGradient(colors: [.white.opacity(0.035), .clear],
                startPoint: .topLeading, endPoint: .bottomTrailing))
        }
        #else
        content
        #endif
    }
}

struct WheelSheen: ViewModifier {
    let diameter: CGFloat
    let rotation: Double
    @Environment(\.accessibilityReduceTransparency) private var simple
    func body(content: Content) -> some View {
        #if !WIDGET_EXTENSION
        if !simple {
            content.colorEffect(ShaderLibrary.knurledMetalSheen(
                .float2(CGPoint(x: diameter / 2, y: diameter / 2)),
                .float(Float(rotation)), .float(1.0)))
        } else {
            content.overlay(LinearGradient(colors: [.white.opacity(0.1), .clear, .black.opacity(0.1)],
                startPoint: .topLeading, endPoint: .bottomTrailing).allowsHitTesting(false))
        }
        #else
        content
        #endif
    }
}

struct RecessedLCDModifier: ViewModifier {
    let palette: HardwareThemePalette
    @Environment(\.accessibilityReduceTransparency) private var simple
    func body(content: Content) -> some View {
        let well = content.overlay {
            RoundedRectangle(cornerRadius: 16).stroke(.black.opacity(0.7), lineWidth: 5)
                .blur(radius: 6).offset(x: 2, y: 3).allowsHitTesting(false)
        }
        #if !WIDGET_EXTENSION
        if !simple {
            well.visualEffect { view, proxy in
                view.layerEffect(ShaderLibrary.recessedLCDGlass(.float2(proxy.size),
                    .float(0.045), .float(palette.theme == .fieldAmber ? 0.32 : 0.10)),
                    maxSampleOffset: CGSize(width: 2, height: 0))
            }
        } else { well }
        #else
        well
        #endif
    }
}

struct HardwareChassisBackground: View {
    let palette: HardwareThemePalette
    var body: some View {
        LinearGradient(colors: [palette.chassisPlate, palette.chassisBase],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
            .overlay(LinearGradient(colors: [.white.opacity(0.065), .clear, .black.opacity(0.055)],
                                    startPoint: .top, endPoint: .bottom))
            .modifier(HardwareGrainModifier(palette: palette))
            .ignoresSafeArea()
            .allowsHitTesting(false)
    }
}
