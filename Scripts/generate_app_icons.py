#!/usr/bin/env python3
"""
DETENT Autonomous High-DPI App Icon Generator
Renders 2048x2048 (2x supersampled) Braun AB1 / Teenage Engineering hardware dial icons
and downsamples cleanly to opaque 1024x1024 RGB PNGs for all 4 chassis + Xcode Contents.json.
"""

import json
import math
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ASSETS_ROOT = os.path.join("DETENT", "Resources", "Assets.xcassets")

THEMES = [
    {
        "set_name": "AppIcon",
        "filename": "icon_chalk_1024.png",
        "bg": (239, 236, 230),
        "wheel": (224, 220, 211),
        "recess": (196, 191, 181),
        "tick_major": (38, 38, 42),
        "tick_minor": (150, 146, 138),
        "accent": (255, 79, 0),
        "dot": (172, 167, 158),
        "grain": 3.2,
    },
    {
        "set_name": "AppIconGraphite",
        "filename": "icon_graphite_1024.png",
        "bg": (22, 23, 25),
        "wheel": (39, 42, 48),
        "recess": (10, 11, 13),
        "tick_major": (218, 222, 229),
        "tick_minor": (88, 94, 104),
        "accent": (245, 196, 0),
        "dot": (9, 10, 12),
        "grain": 4.0,
    },
    {
        "set_name": "AppIconAmber",
        "filename": "icon_amber_1024.png",
        "bg": (6, 4, 2),
        "wheel": (22, 16, 10),
        "recess": (0, 0, 0),
        "tick_major": (255, 140, 26),
        "tick_minor": (110, 58, 12),
        "accent": (255, 122, 0),
        "dot": (48, 26, 8),
        "grain": 1.6,
    },
    {
        "set_name": "AppIconOP1",
        "filename": "icon_op1_1024.png",
        "bg": (223, 226, 230),
        "wheel": (205, 210, 218),
        "recess": (166, 173, 184),
        "tick_major": (28, 32, 38),
        "tick_minor": (128, 136, 148),
        "accent": (232, 69, 43),
        "dot": (132, 140, 152),
        "grain": 4.4,
    },
]


def render_icon(spec: dict) -> Image.Image:
    S = 2048
    rng = np.random.default_rng(42)

    # 1. Base matte anodized plate with subtle directional top-left studio light gradient + grain
    yy, xx = np.mgrid[0:S, 0:S].astype(np.float32) / float(S)
    light = ((1.0 - (xx * 0.55 + yy * 0.55)) - 0.45) * 18.0
    noise = rng.normal(0.0, spec["grain"], (S, S)).astype(np.float32)
    base = np.zeros((S, S, 3), dtype=np.float32)
    for c in range(3):
        base[:, :, c] = np.clip(spec["bg"][c] + light + noise, 0, 255)
    img = Image.fromarray(base.astype(np.uint8), mode="RGB").convert("RGBA")
    draw = ImageDraw.Draw(img)

    # 2. Top-left Braun 4x3 machined speaker grille perforations
    for r in range(3):
        for col in range(4):
            cx = 230 + col * 86
            cy = 230 + r * 86
            rad = 22
            draw.ellipse((cx - rad, cy - rad, cx + rad, cy + rad), fill=spec["dot"] + (255,))

    # 3. Top-right recessed glowing hardware status LED + bloom
    led_cx, led_cy, led_r = 1790, 270, 56
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    gdraw.ellipse((led_cx - 125, led_cy - 125, led_cx + 125, led_cy + 125), fill=spec["accent"] + (145,))
    glow = glow.filter(ImageFilter.GaussianBlur(radius=48))
    img = Image.alpha_composite(img, glow)
    draw = ImageDraw.Draw(img)
    draw.ellipse((led_cx - led_r - 12, led_cy - led_r - 12, led_cx + led_r + 12, led_cy + led_r + 12), fill=spec["recess"] + (255,))
    draw.ellipse((led_cx - led_r, led_cy - led_r, led_cx + led_r, led_cy + led_r), fill=spec["accent"] + (255,))

    # 4. Hero centered-low knurled rotary dial
    cx, cy = S // 2, int(S * 0.545)
    dial_r = 650

    # Cast shadow beneath raised aluminum wheel
    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sdraw = ImageDraw.Draw(shadow)
    sdraw.ellipse((cx - dial_r - 10, cy - dial_r + 36, cx + dial_r + 10, cy + dial_r + 68), fill=(0, 0, 0, 95))
    shadow = shadow.filter(ImageFilter.GaussianBlur(radius=38))
    img = Image.alpha_composite(img, shadow)
    draw = ImageDraw.Draw(img)

    # Recessed outer channel groove
    draw.ellipse((cx - dial_r - 36, cy - dial_r - 36, cx + dial_r + 36, cy + dial_r + 36), fill=spec["recess"] + (255,))
    # Outer knurled bezel ring (60 machined teeth)
    draw.ellipse((cx - dial_r, cy - dial_r, cx + dial_r, cy + dial_r), fill=spec["wheel"] + (255,))
    for i in range(60):
        ang = (2.0 * math.pi * i) / 60.0
        is_major = (i % 5 == 0)
        r_out = dial_r - 18
        r_in = dial_r - (78 if is_major else 44)
        w = 14 if is_major else 7
        col = spec["tick_major"] if is_major else spec["tick_minor"]
        x0, y0 = cx + r_in * math.cos(ang), cy + r_in * math.sin(ang)
        x1, y1 = cx + r_out * math.cos(ang), cy + r_out * math.sin(ang)
        draw.line((x0, y0, x1, y1), fill=col + (255,), width=w)

    # Inner recessed metallic hub circle
    hub_r = 240
    draw.ellipse((cx - hub_r, cy - hub_r, cx + hub_r, cy + hub_r), fill=spec["recess"] + (190,))
    draw.ellipse((cx - hub_r + 14, cy - hub_r + 14, cx + hub_r - 14, cy + hub_r - 14), fill=spec["wheel"] + (255,))

    # Signature bold 12-o'clock machined Braun Accent Pointer Notch
    pw, ph = 54, 240
    draw.rounded_rectangle(
        (cx - pw // 2, cy - dial_r + 92, cx + pw // 2, cy - dial_r + 92 + ph),
        radius=27,
        fill=spec["accent"] + (255,),
    )

    # Downsample 2048 -> 1024 opaque RGB (zero alpha channel for App Store compliance!)
    return img.convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)


def write_asset_catalog() -> None:
    os.makedirs(ASSETS_ROOT, exist_ok=True)
    with open(os.path.join(ASSETS_ROOT, "Contents.json"), "w") as f:
        json.dump({"info": {"author": "xcode", "version": 1}}, f, indent=2)

    for spec in THEMES:
        icon_dir = os.path.join(ASSETS_ROOT, f"{spec['set_name']}.appiconset")
        os.makedirs(icon_dir, exist_ok=True)
        icon_img = render_icon(spec)
        out_path = os.path.join(icon_dir, spec["filename"])
        icon_img.save(out_path, format="PNG", optimize=True)
        contents = {
            "images": [
                {
                    "filename": spec["filename"],
                    "idiom": "universal",
                    "platform": "ios",
                    "size": "1024x1024",
                }
            ],
            "info": {"author": "xcode", "version": 1},
        }
        with open(os.path.join(icon_dir, "Contents.json"), "w") as f:
            json.dump(contents, f, indent=2)
        print(f"Generated {out_path} (1024x1024 RGB)")

    # Write LaunchBackground.colorset & AccentColor.colorset
    color_sets = {
        "LaunchBackground.colorset": [
            {"idiom": "universal", "color": {"color-space": "srgb", "components": {"red": "0.937", "green": "0.925", "blue": "0.902", "alpha": "1.000"}}},
            {"idiom": "universal", "appearances": [{"appearance": "luminosity", "value": "dark"}], "color": {"color-space": "srgb", "components": {"red": "0.086", "green": "0.090", "blue": "0.098", "alpha": "1.000"}}},
        ],
        "AccentColor.colorset": [
            {"idiom": "universal", "color": {"color-space": "srgb", "components": {"red": "1.000", "green": "0.310", "blue": "0.000", "alpha": "1.000"}}},
        ],
    }
    for cname, colors in color_sets.items():
        cdir = os.path.join(ASSETS_ROOT, cname)
        os.makedirs(cdir, exist_ok=True)
        with open(os.path.join(cdir, "Contents.json"), "w") as f:
            json.dump({"colors": colors, "info": {"author": "xcode", "version": 1}}, f, indent=2)


if __name__ == "__main__":
    write_asset_catalog()
