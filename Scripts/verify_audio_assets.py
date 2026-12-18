#!/usr/bin/env python3
"""Validates all 6 generated .caf alarm tones for CAF header integrity, 48kHz PCM, duration, peak, RMS, and DC balance."""

import math
import os
import struct
import sys
import numpy as np

EXPECTED = [
    "dieter_pulse.caf",
    "warm_marimba.caf",
    "analog_quartz.caf",
    "alpine_bell.caf",
    "tape_chord.caf",
    "heavy_brass.caf",
]
SOUNDS_DIR = os.path.join("DETENT", "Resources", "Sounds")


def validate_caf(path: str) -> None:
    with open(path, "rb") as f:
        raw = f.read()
    assert len(raw) > 1024, f"{path}: file suspiciously tiny"
    magic, ver, flags = struct.unpack(">4sHH", raw[:8])
    assert magic == b"caff" and ver == 1, f"{path}: invalid CAF header ({magic}, v{ver})"

    pos = 8
    desc = None
    pcm_bytes = None
    while pos + 12 <= len(raw):
        ctype, csize = struct.unpack(">4sq", raw[pos:pos + 12])
        payload = raw[pos + 12:pos + 12 + csize]
        pos += 12 + csize
        if ctype == b"desc":
            desc = struct.unpack(">d4sIIIII", payload[:32])
        elif ctype == b"data":
            pcm_bytes = payload[4:]  # skip 4-byte mEditCount

    assert desc is not None, f"{path}: missing desc chunk"
    assert pcm_bytes is not None, f"{path}: missing data chunk"
    sr, fmt_id, fmt_flags, bpp, fpp, ch, bits = desc
    assert sr == 48000.0 and fmt_id == b"lpcm" and ch == 1 and bits == 16 and fmt_flags == 2, f"{path}: bad desc {desc}"

    samples = np.frombuffer(pcm_bytes, dtype="<i2").astype(np.float64) / 32767.0
    duration = len(samples) / sr
    assert 15.0 <= duration <= 28.5, f"{path}: duration {duration:.2f}s outside [15.0, 28.5]"
    assert np.all(np.isfinite(samples)), f"{path}: NaN/Inf detected"

    peak = float(np.max(np.abs(samples)))
    rms_db = 20.0 * math.log10(float(np.sqrt(np.mean(samples ** 2))) + 1e-12)
    dc = abs(float(np.mean(samples)))
    assert 0.30 <= peak <= 0.96, f"{path}: peak {peak:.3f} out of range"
    assert -20.0 <= rms_db <= -9.0, f"{path}: RMS {rms_db:.2f} dBFS out of range"
    assert dc < 0.005, f"{path}: DC offset too high ({dc:.5f})"
    print(f"OK {os.path.basename(path):20s} | {duration:5.2f}s | Peak {peak:.3f} | RMS {rms_db:6.2f} dBFS | DC {dc:.6f}")


def main() -> None:
    for fname in EXPECTED:
        p = os.path.join(SOUNDS_DIR, fname)
        if not os.path.exists(p):
            print(f"FAIL: Missing {p}")
            sys.exit(1)
        validate_caf(p)
    print("ALL 6 .CAF AUDIO ASSETS PASSED DSP VERIFICATION!")


if __name__ == "__main__":
    main()
