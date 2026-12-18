#!/usr/bin/env python3
"""
DETENT Automated App Store Marketing Slide Composer
Reads raw Simulator PNGs exported from VisualAuditUITests (.xcresult) and composes
6 opaque 1320x2868px (6.9-inch iPhone) Braun-editorial App Store slides into AppStore/Screenshots/.
"""

import argparse
import glob
import os
import textwrap
from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1320, 2868

SLIDES = [
    {
        "out": "Slide_01_Hero_Chalk.png",
        "src_token": "02_console_chalk",
        "bg": (239, 236, 230),
        "ink": (24, 24, 26),
        "sub": (104, 102, 96),
        "accent": (255, 79, 0),
        "eyebrow": "01 // TACTILE INSTRUMENT",
        "headline": "THE ALARM CLOCK\nTHAT FEELS REAL.",
        "subhead": "Spin the machined dial. Flip the switch. Zero ads forever.",
    },
    {
        "out": "Slide_02_SafeCracker.png",
        "src_token": "06_disarm_safecracker",
        "bg": (22, 23, 25),
        "ink": (240, 242, 245),
        "sub": (132, 137, 148),
        "accent": (255, 79, 0),
        "eyebrow": "02 // PHYSICAL DISARM",
        "headline": "CRACK THE LOCK\nTO WAKE UP.",
        "subhead": "Tactile hardware puzzles — no math homework or pushups.",
    },
    {
        "out": "Slide_03_Breaker_DualHold.png",
        "src_token": "07_disarm_breaker",
        "bg": (22, 23, 25),
        "ink": (240, 242, 245),
        "sub": (132, 137, 148),
        "accent": (245, 196, 0),
        "eyebrow": "03 // HEAVY SLEEPERS",
        "headline": "THREE WAYS TO\nBEAT SNOOZE.",
        "subhead": "Safe-Cracker, Breaker Panel, Dual-Hold & 5-Min Wake Check.",
    },
    {
        "out": "Slide_04_Nightstand_Amber.png",
        "src_token": "04_console_amber",
        "bg": (0, 0, 0),
        "ink": (255, 140, 26),
        "sub": (180, 102, 24),
        "accent": (255, 122, 0),
        "eyebrow": "04 // STANDBY & OLED",
        "headline": "A DESIGN OBJECT ON\nYOUR NIGHTSTAND.",
        "subhead": "True-black Field Amber OLED + 4 Braun-inspired chassis.",
    },
    {
        "out": "Slide_05_WindDown.png",
        "src_token": "09_winddown_drawer",
        "bg": (223, 226, 230),
        "ink": (21, 24, 28),
        "sub": (94, 101, 112),
        "accent": (232, 69, 43),
        "eyebrow": "05 // BEDTIME DSP",
        "headline": "DRIFT OFF.\nWAKE SHARP.",
        "subhead": "3-fader Brown Drone, Warm Rain & Fan fade-out console.",
    },
    {
        "out": "Slide_06_Telemetry_Streak.png",
        "src_token": "11_telemetry_grid",
        "bg": (239, 236, 230),
        "ink": (24, 24, 26),
        "sub": (104, 102, 96),
        "accent": (255, 79, 0),
        "eyebrow": "06 // PRIVATE TELEMETRY",
        "headline": "TRACK YOUR\nFIRST-RING STREAK.",
        "subhead": "90-day wake grid. Private iCloud sync. Fair Annual or Lifetime.",
    },
]


def load_font(size: int, bold: bool = True) -> ImageFont.FreeTypeFont:
    candidates = [
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf" if bold else "/System/Library/Fonts/Supplemental/Arial.ttf",
        "/System/Library/Fonts/Helvetica.ttc",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf" if bold else "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
    ]
    for path in candidates:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size=size)
            except OSError:
                continue
    return ImageFont.load_default()


def find_source_png(input_dir: str, token: str) -> str | None:
    matches = sorted(glob.glob(os.path.join(input_dir, "**", f"*{token}*.png"), recursive=True))
    return matches[0] if matches else None


def round_mask(size: tuple[int, int], radius: int) -> Image.Image:
    m = Image.new("L", size, 0)
    d = ImageDraw.Draw(m)
    d.rounded_rectangle((0, 0, size[0], size[1]), radius=radius, fill=255)
    return m


def compose_slide(spec: dict, src_path: str, out_path: str) -> None:
    canvas = Image.new("RGBA", (W, H), spec["bg"] + (255,))
    draw = ImageDraw.Draw(canvas)

    f_eyebrow = load_font(32, bold=True)
    f_head = load_font(86, bold=True)
    f_sub = load_font(40, bold=False)

    while draw.multiline_textbbox((0,0), spec["headline"], font=f_head, spacing=12)[2] > 1140:
        f_head = load_font(f_head.size - 2)
    # Top eyebrow pill
    eyebrow = spec["eyebrow"]
    draw.rounded_rectangle((90, 96, 146 + draw.textlength(eyebrow, font=f_eyebrow), 156), radius=14, fill=spec["accent"] + (255,))
    draw.text((118, 108), eyebrow, font=f_eyebrow, fill=(255, 255, 255, 255))

    # Bold 2-line Swiss headline
    draw.multiline_text((90, 196), spec["headline"], font=f_head, fill=spec["ink"] + (255,), spacing=12)

    # Crisp wrapped subhead
    wrapped_sub = "\n".join(textwrap.wrap(spec["subhead"], width=44))
    draw.multiline_text((90, 424), wrapped_sub, font=f_sub, fill=spec["sub"] + (255,), spacing=10)

    # Framed iPhone bezel hosting the real Simulator screenshot
    phone_w = 1040
    src = Image.open(src_path).convert("RGBA")
    scale = phone_w / float(src.width)
    phone_h = int(src.height * scale)
    resized = src.resize((phone_w, phone_h), Image.Resampling.LANCZOS)

    px = (W - phone_w) // 2
    py = 610
    bezel_pad = 22
    outer_r = 136
    inner_r = 114

    # Soft physical studio shadow beneath titanium iPhone frame
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sdraw = ImageDraw.Draw(shadow)
    sdraw.rounded_rectangle(
        (px - bezel_pad, py - bezel_pad + 34, px + phone_w + bezel_pad, py + phone_h + bezel_pad + 34),
        radius=outer_r,
        fill=(0, 0, 0, 115),
    )
    shadow = shadow.filter(ImageFilter.GaussianBlur(radius=42))
    canvas = Image.alpha_composite(canvas, shadow)
    draw = ImageDraw.Draw(canvas)

    # Machined dark titanium bezel shell
    draw.rounded_rectangle(
        (px - bezel_pad, py - bezel_pad, px + phone_w + bezel_pad, py + phone_h + bezel_pad),
        radius=outer_r,
        fill=(18, 19, 22, 255),
        outline=(82, 86, 94, 255),
        width=5,
    )

    # Composite rounded live Simulator screenshot inside bezel
    mask = round_mask((phone_w, phone_h), inner_r)
    canvas.paste(resized, (px, py), mask)

    token = {"07_disarm_breaker":"08_disarm_dualhold", "04_console_amber":"10_nightstand_dock"}.get(spec["src_token"])
    if token:
        inset = Image.open(find_source_png(os.path.dirname(src_path), token)).convert("RGBA")
        inset.thumbnail((920, 462) if token.startswith("10") else (360, 780))
        inset.putalpha(round_mask(inset.size, 42))
        if token.startswith("10"):
            inset = inset.rotate(-4, expand=True, resample=Image.Resampling.BICUBIC)
        canvas.alpha_composite(inset, (W-inset.width-64, H-inset.height-126))
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    canvas.convert("RGB").save(out_path, format="PNG", optimize=True)
    print(f"Composed App Store slide: {out_path} ({W}x{H} RGB)")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input-dir", required=True)
    parser.add_argument("--output-dir", required=True)
    args = parser.parse_args()

    import json, re, shutil
    from pathlib import Path
    root = Path(args.input_dir)
    manifest = root / "manifest.json"
    tokens = re.findall(r'captureScreen\(named: "([^"]+)"', Path("DETENTUITests/VisualAuditUITests.swift").read_text())
    assert len(set(tokens)) == 14
    def normalize(obj):
        if isinstance(obj, list):
            for item in obj: normalize(item)
        elif isinstance(obj, dict):
            if "exportedFileName" in obj:
                name = obj.get("suggestedHumanReadableName", "") or obj.get("name", "")
                token = next((t for t in tokens if t in name), None)
                if token:
                    src = root / obj["exportedFileName"]
                    dest = root / (token + ".png")
                    if src != dest: shutil.copyfile(src, dest)
            for item in obj.values(): normalize(item)
    if manifest.exists(): normalize(json.loads(manifest.read_text()))
    for token in tokens:
        raw = find_source_png(args.input_dir, token)
        if not raw: raise RuntimeError(f"Missing {token}: {list(root.iterdir())}")
        with Image.open(raw) as image:
            assert image.format == "PNG"
            if token == "10_nightstand_dock": assert image.width > image.height, image.size
            image.verify()
        print("Verified attachment", token)
    composed = 0
    for spec in SLIDES:
        src = find_source_png(args.input_dir, spec["src_token"])
        if not src:
            print(f"WARN: Missing raw screenshot matching '{spec['src_token']}' in {args.input_dir}")
            continue
        compose_slide(spec, src, os.path.join(args.output_dir, spec["out"]))
        with Image.open(os.path.join(args.output_dir, spec["out"])) as result:
            assert result.size == (1320, 2868) and result.mode == "RGB"
        composed += 1
    assert composed == 6
    print(f"Finished composing {composed}/{len(SLIDES)} App Store marketing slides.")


if __name__ == "__main__":
    main()
