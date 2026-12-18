#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

// Deterministic high-frequency hash for micro-bead anodized texture (zero texture PNG needed)
static inline float detentHash21(float2 p) {
    p = fract(p * float2(234.34, 435.345));
    p += dot(p, p + 34.23);
    return fract(p.x * p.y);
}

// 1. Bead-blasted anodized aluminum / matte ABS polycarbonate chassis grain
[[ stitchable ]] half4 anodizedGrain(
    float2 position,
    half4 color,
    float intensity,
    float directionalStreak
) {
    if (color.a <= 0.001h) {
        return color;
    }
    // Combine isotropic matte micro-grain with optional subtle horizontal brushed-aluminum streak (OP-1 Silver)
    float isoNoise = detentHash21(floor(position * 1.5)) - 0.5;
    float brushedNoise = detentHash21(float2(floor(position.x * 0.12), floor(position.y * 1.8))) - 0.5;
    float combined = mix(isoNoise, brushedNoise, clamp(directionalStreak, 0.0, 1.0));
    half delta = half(combined * intensity);
    half3 rgb = clamp(color.rgb + delta, half3(0.0h), half3(1.0h));
    return half4(rgb, color.a);
}

// 2. Recessed LCD glass optic overlay (subtle corner vignette + warm scanline micro-grid + top glass reflection)
[[ stitchable ]] half4 recessedLCDGlass(
    float2 position,
    SwiftUI::Layer layer,
    float2 size,
    float scanlineStrength,
    float bloomStrength
) {
    half4 base = layer.sample(position);
    float2 uv = position / max(size, float2(1.0));

    // Gentle radial edge darkening simulating deep bezel recess
    float2 centered = (uv - 0.5) * 2.0;
    float vignette = 1.0 - dot(centered, centered) * 0.14;

    // Subtle 2px horizontal LCD matrix scanlines
    float scan = 1.0 - (sin(position.y * 3.14159265) * 0.5 + 0.5) * scanlineStrength;

    // Subtle phosphor horizontal bloom sampling adjacent pixels
    half4 leftSample  = layer.sample(position + float2(-1.5, 0.0));
    half4 rightSample = layer.sample(position + float2( 1.5, 0.0));
    half3 bloom = (leftSample.rgb + rightSample.rgb) * half(0.5 * bloomStrength);

    // Subtle anti-reflective diagonal glass sheen along top-left 28%
    float diag = clamp(1.0 - (uv.x * 0.55 + uv.y * 1.25), 0.0, 1.0);
    half glassSheen = half(pow(diag, 3.2) * 0.045);

    half3 result = (base.rgb + bloom) * half(vignette * scan) + glassSheen;
    return half4(clamp(result, half3(0.0h), half3(1.0h)), base.a);
}

// 3. Precision machined radial knurling sheen for the central Rotary Dial
[[ stitchable ]] half4 knurledMetalSheen(
    float2 position,
    half4 color,
    float2 center,
    float rotationRadians,
    float sheenStrength
) {
    if (color.a <= 0.001h) {
        return color;
    }
    float2 delta = position - center;
    float angle = atan2(delta.y, delta.x) - rotationRadians;
    // Conic anisotropic brushed metal highlight responding dynamically to dial rotation
    float anisotropic = cos(angle * 2.0 - 0.785398) * 0.5 + 0.5;
    float fineGrooves = sin(angle * 120.0) * 0.012;
    half modulation = half((anisotropic - 0.5) * sheenStrength + fineGrooves);
    half3 rgb = clamp(color.rgb + modulation, half3(0.0h), half3(1.0h));
    return half4(rgb, color.a);
}
