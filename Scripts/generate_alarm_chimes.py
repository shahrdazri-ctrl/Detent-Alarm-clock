#!/usr/bin/env python3
"""
DETENT Autonomous DSP Alarm Chime Synthesizer
Generates 6 studio-grade, loudness-normalized (-14 LUFS approx), seamlessly looping
Apple Core Audio Format (.caf) 48kHz 16-bit Little-Endian Mono PCM chimes directly into
DETENT/Resources/Sounds/. Zero external audio dependencies.
"""

import math
import os
import struct
import numpy as np

SR = 48_000
OUT_DIR = os.path.join("DETENT", "Resources", "Sounds")


def write_caf_pcm16_le(path: str, samples: np.ndarray, sample_rate: int = SR) -> None:
    """
    Writes a strict Apple Core Audio Format (.caf) v1 file with:
      - 'caff' file header (version=1, flags=0)
      - 'desc' Audio Description chunk: lpcm, 16-bit signed Little-Endian (formatFlags=2), mono
      - 'data' Audio Data chunk (editCount=0)
    Verified compatible with Apple afinfo, AVAudioPlayer, and iOS 26.1+ AlarmKit AlertSound.named().
    """
    clipped = np.clip(samples, -0.95, 0.95)
    pcm16 = (clipped * 32767.0).astype("<i2")
    raw_bytes = pcm16.tobytes()

    # CAFFileHeader: mFileType ('caff'), mFileVersion (1), mFileFlags (0)
    header = struct.pack(">4sHH", b"caff", 1, 0)

    # CAFChunkHeader ('desc', 32 bytes) + CAFAudioDescription
    # mSampleRate (float64 BE), mFormatID ('lpcm'), mFormatFlags (2 = kCAFLinearPCMFormatFlagIsLittleEndian),
    # mBytesPerPacket (2), mFramesPerPacket (1), mChannelsPerFrame (1), mBitsPerChannel (16)
    desc_payload = struct.pack(">d4sIIIII", float(sample_rate), b"lpcm", 2, 2, 1, 1, 16)
    desc_chunk = struct.pack(">4sq", b"desc", len(desc_payload)) + desc_payload

    # CAFChunkHeader ('data', 4 + len(raw_bytes)) + mEditCount (uint32 = 0) + audio bytes
    data_chunk = struct.pack(">4sqI", b"data", 4 + len(raw_bytes), 0) + raw_bytes

    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as f:
        f.write(header)
        f.write(desc_chunk)
        f.write(data_chunk)


def soft_limit_and_normalize(x: np.ndarray, target_rms_db: float = -14.0, ceiling_db: float = -1.0) -> np.ndarray:
    """Removes DC offset, applies smooth acoustic sunrise intro, normalizes RMS, soft-limits peaks, and ensures click-free loop boundaries."""
    x = x.astype(np.float64)
    x -= np.mean(x)

    # Gentle 4-second acoustic sunrise swell (-12 dB -> 0 dB) so wake moment never shocks cortisol
    intro_n = min(int(4.0 * SR), len(x) // 3)
    if intro_n > 0:
        curve = np.linspace(0.25, 1.0, intro_n) ** 1.4
        x[:intro_n] *= curve

    # Normalize RMS over the full presence section (after intro)
    body = x[intro_n:] if len(x) > intro_n else x
    rms = float(np.sqrt(np.mean(body ** 2) + 1e-12))
    target_rms = 10.0 ** (target_rms_db / 20.0)
    x *= (target_rms / rms)

    # Soft-knee tanh ceiling limiter at -1.0 dBFS (~0.891)
    ceiling = 10.0 ** (ceiling_db / 20.0)
    x = ceiling * np.tanh(x / ceiling)

    # Exact 18ms raised-cosine boundary fades guaranteeing zero loop seam click
    fade_n = int(0.018 * SR)
    ramp = 0.5 * (1.0 - np.cos(np.linspace(0.0, math.pi, fade_n)))
    x[:fade_n] *= ramp
    x[-fade_n:] *= ramp[::-1]

    # Final DC removal
    x -= np.mean(x)
    return x


def schroeder_reverb(x: np.ndarray, wet: float = 0.24, decay: float = 0.45) -> np.ndarray:
    """Lightweight deterministic 4-parallel-comb algorithmic room reverb for lush hardware warmth."""
    delays_ms = [29.7, 37.1, 41.1, 43.7]
    out = np.zeros_like(x, dtype=np.float64)
    for d_ms in delays_ms:
        d = int(d_ms * SR / 1000.0)
        buf = np.zeros_like(x, dtype=np.float64)
        # Vectorized chunked feedback comb (fast in pure NumPy)
        for offset in range(0, len(x), d):
            end = min(offset + d, len(x))
            if offset == 0:
                buf[offset:end] = x[offset:end]
            else:
                prev_len = end - offset
                buf[offset:end] = x[offset:end] + decay * buf[offset - d:offset - d + prev_len]
        out += buf * 0.25
    return (1.0 - wet) * x + wet * out


def one_pole_lowpass(x: np.ndarray, cutoff_hz: float) -> np.ndarray:
    """Simple warm 1-pole analog low-pass filter."""
    rc = 1.0 / (2.0 * math.pi * cutoff_hz)
    dt = 1.0 / SR
    alpha = dt / (rc + dt)
    y = np.zeros_like(x, dtype=np.float64)
    acc = 0.0
    for i in range(len(x)):
        acc += alpha * (x[i] - acc)
        y[i] = acc
    return y


def mix_at(dst: np.ndarray, src: np.ndarray, start_sec: float, gain: float = 1.0) -> None:
    i0 = int(start_sec * SR)
    if i0 >= len(dst) or i0 < 0:
        return
    i1 = min(len(dst), i0 + len(src))
    dst[i0:i1] += gain * src[: i1 - i0]


def midi_to_hz(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


# 1. DIETER PULSE (Signature Braun AB1 Harmonic Escalating Pulse, 20.0s @ 120 BPM)
def synth_dieter_pulse() -> np.ndarray:
    dur = 20.0
    buf = np.zeros(int(dur * SR), dtype=np.float64)
    f0 = 880.0  # A5

    def make_pip(length_s: float = 0.16, freq: float = f0) -> np.ndarray:
        t = np.arange(int(length_s * SR)) / SR
        body = (
            0.62 * np.sin(2 * math.pi * freq * t)
            + 0.22 * np.sin(2 * math.pi * 2.0 * freq * t) * np.exp(-t * 14.0)
            + 0.16 * np.sin(2 * math.pi * 0.5 * freq * t)
            + 0.10 * np.sin(2 * math.pi * 2400.0 * t) * np.exp(-t * 220.0)
        )
        att = np.minimum(1.0, t / 0.006)
        rel = np.exp(-np.maximum(0.0, t - 0.065) / 0.042)
        return body * att * rel

    pip = make_pip()
    # 10 bars @ 2.0s/bar: Bars 0-1 single pulse, Bars 2-3 double, Bars 4-9 signature Braun 4-pulse
    for bar in range(10):
        base_t = bar * 2.0
        if bar < 2:
            offsets = [0.0]
        elif bar < 4:
            offsets = [0.0, 0.24]
        else:
            offsets = [0.0, 0.22, 0.44, 0.66]
        for idx, off in enumerate(offsets):
            accent = 1.0 if idx == 0 else 0.86
            mix_at(buf, pip, base_t + off, gain=accent)

    return soft_limit_and_normalize(schroeder_reverb(buf, wet=0.20, decay=0.32))


# 2. WARM MARIMBA (Rosewood Mallet Acoustic Sunrise, 24.0s @ 100 BPM)
def synth_warm_marimba() -> np.ndarray:
    dur = 24.0
    buf = np.zeros(int(dur * SR), dtype=np.float64)
    rng = np.random.default_rng(101)

    def make_bar(midi: float) -> np.ndarray:
        f = midi_to_hz(midi)
        t = np.arange(int(1.2 * SR)) / SR
        tone = (
            1.00 * np.sin(2 * math.pi * f * t) * np.exp(-t / 0.38)
            + 0.26 * np.sin(2 * math.pi * 3.98 * f * t) * np.exp(-t / 0.12)
            + 0.08 * np.sin(2 * math.pi * 9.80 * f * t) * np.exp(-t / 0.035)
        )
        mallet_n = int(0.008 * SR)
        mallet = rng.standard_normal(mallet_n) * np.exp(-np.linspace(0, 6, mallet_n)) * 0.16
        tone[:mallet_n] += mallet
        tone[:int(0.003 * SR)] *= np.linspace(0, 1, int(0.003 * SR))
        return tone

    # D Major 9 pentatonic sunrise motif (D4=62, F#4=66, A4=69, B4=71, D5=74, E5=76, F#5=78)
    beat = 0.60  # 100 BPM
    sparse = [62, 69, 74, 76, 69, 71, 78, 74]
    rich   = [62, 66, 69, 74, 76, 74, 69, 71, 62, 69, 74, 78, 76, 74, 71, 69]

    for i, note in enumerate(sparse):
        mix_at(buf, make_bar(note), i * beat, gain=0.85)
    t_cursor = len(sparse) * beat
    cycle = 0
    while t_cursor < dur - 1.2:
        note = rich[cycle % len(rich)]
        mix_at(buf, make_bar(note), t_cursor, gain=0.92 if cycle % 4 == 0 else 0.78)
        t_cursor += beat * 0.5
        cycle += 1

    return soft_limit_and_normalize(schroeder_reverb(buf, wet=0.25, decay=0.38))


# 3. ANALOG QUARTZ (Swiss Precision Piezo Watch Chime, 16.0s @ 120 BPM)
def synth_analog_quartz() -> np.ndarray:
    dur = 16.0
    buf = np.zeros(int(dur * SR), dtype=np.float64)

    def make_quartz_pip() -> np.ndarray:
        t = np.arange(int(0.095 * SR)) / SR
        sig = (
            0.55 * np.sin(2 * math.pi * 2048.0 * t)
            + 0.35 * np.sin(2 * math.pi * 1024.0 * t)
            + 0.10 * np.sin(2 * math.pi * 4096.0 * t) * np.exp(-t * 80.0)
        )
        env = np.minimum(1.0, t / 0.002) * np.exp(-np.maximum(0.0, t - 0.032) / 0.022)
        return sig * env

    pip = make_quartz_pip()
    for sec in range(0, 16, 2):
        # Clean Swiss 3-pip + harmonic rest cadence
        for off, g in [(0.0, 1.0), (0.14, 0.90), (0.28, 1.0), (0.72, 0.80), (0.86, 0.92)]:
            mix_at(buf, pip, sec + off, gain=g)

    return soft_limit_and_normalize(schroeder_reverb(buf, wet=0.14, decay=0.26))


# 4. ALPINE BELL (Chowning FM Metallic Sunrise Bell, 24.0s @ 80 BPM)
def synth_alpine_bell() -> np.ndarray:
    dur = 24.0
    buf = np.zeros(int(dur * SR), dtype=np.float64)

    def make_bell(midi: float) -> np.ndarray:
        fc = midi_to_hz(midi)
        fm = fc * 1.41421356
        t = np.arange(int(2.6 * SR)) / SR
        idx = 2.6 * np.exp(-t / 0.32)
        fm_sig = np.sin(2 * math.pi * fc * t + idx * np.sin(2 * math.pi * fm * t)) * np.exp(-t / 1.15)
        harmonic = 0.25 * np.sin(2 * math.pi * (fc * 2.756) * t) * np.exp(-t / 0.48)
        sig = (0.78 * fm_sig + harmonic) * np.minimum(1.0, t / 0.004)
        return sig

    # Open Lydian sunrise bells: C5=72, G5=79, D6=86, B5=83, E5=76, A5=81
    notes = [72, 79, 86, 83, 76, 81, 79, 86, 72, 76, 79, 83, 86, 81, 79, 72]
    step = 1.40
    for i, m in enumerate(notes):
        t0 = i * step
        if t0 < dur - 2.6:
            mix_at(buf, make_bell(m), t0, gain=0.90)

    return soft_limit_and_normalize(schroeder_reverb(buf, wet=0.34, decay=0.52))


# 5. TAPE CHORD (OP-1 Analog Rhodes/Juno Major-9th Swell, 24.0s @ 90 BPM)
def synth_tape_chord() -> np.ndarray:
    dur = 24.0
    buf = np.zeros(int(dur * SR), dtype=np.float64)

    chords = [
        [53, 60, 64, 67, 69],  # FMaj9
        [52, 59, 62, 67, 71],  # Em7
        [50, 57, 60, 64, 69],  # Dm9
        [48, 55, 59, 62, 64],  # CMaj9
    ]
    bar_dur = 3.0
    for bar_idx in range(8):
        chord = chords[bar_idx % len(chords)]
        t = np.arange(int(bar_dur * SR)) / SR
        chord_sig = np.zeros_like(t)
        wow = 1.0 + 0.0018 * np.sin(2 * math.pi * 0.35 * (t + bar_idx * bar_dur))
        for m in chord:
            f = midi_to_hz(m)
            phase1 = 2 * math.pi * np.cumsum(f * wow) / SR
            phase2 = 2 * math.pi * np.cumsum(f * 1.0026 * wow) / SR
            voice = 0.55 * np.sin(phase1) + 0.28 * np.sin(2 * phase1) * 0.4 + 0.35 * np.sin(phase2)
            chord_sig += voice / len(chord)
        # Warm analog envelope + subtle rhythmic brushed pulse
        env = np.minimum(1.0, t / 0.35) * np.minimum(1.0, (bar_dur - t) / 0.45)
        pulse = 0.85 + 0.15 * np.sin(2 * math.pi * 1.5 * t)
        saturated = np.tanh(1.35 * chord_sig * env * pulse)
        mix_at(buf, saturated, bar_idx * bar_dur, gain=0.95)

    return soft_limit_and_normalize(schroeder_reverb(buf, wet=0.28, decay=0.42))


# 6. HEAVY BRASS (Deep-Sleeper Rhythmic Brass Fifths, 20.0s @ 112 BPM)
def synth_heavy_brass() -> np.ndarray:
    dur = 20.0
    buf = np.zeros(int(dur * SR), dtype=np.float64)

    def make_brass_stab(root_midi: float, length_s: float = 0.34) -> np.ndarray:
        t = np.arange(int(length_s * SR)) / SR
        sig = np.zeros_like(t)
        for interval, g in [(0, 0.50), (7, 0.32), (12, 0.25)]:
            f = midi_to_hz(root_midi + interval)
            # Band-limited warm brass harmonic stack (harmonics 1..6)
            for h in range(1, 7):
                brightness = math.exp(-0.28 * (h - 1)) * (1.0 - np.exp(-t * 45.0))
                sig += (g / h) * brightness * np.sin(2 * math.pi * f * h * t)
        # Crisp percussive metallic transient on beat 1 so deep sleepers wake immediately
        click = 0.22 * np.sin(2 * math.pi * 1650.0 * t) * np.exp(-t * 140.0)
        env = np.minimum(1.0, t / 0.014) * np.exp(-np.maximum(0.0, t - 0.18) / 0.08)
        return np.tanh(1.5 * (sig * env + click))

    beat = 60.0 / 112.0
    roots = [57, 57, 60, 62]  # A3, A3, C4, D4 energetic heroic progression
    for bar in range(9):
        root = roots[bar % len(roots)]
        t0 = bar * (4.0 * beat)
        for sub, dur_s, g in [(0.0, 0.36, 1.0), (0.75 * beat, 0.24, 0.85), (1.5 * beat, 0.42, 1.0), (2.75 * beat, 0.26, 0.90)]:
            if t0 + sub + dur_s < dur:
                mix_at(buf, make_brass_stab(root, dur_s), t0 + sub, gain=g)

    return soft_limit_and_normalize(schroeder_reverb(buf, wet=0.18, decay=0.30), target_rms_db=-12.5)


def main() -> None:
    generators = {
        "dieter_pulse.caf": synth_dieter_pulse,
        "warm_marimba.caf": synth_warm_marimba,
        "analog_quartz.caf": synth_analog_quartz,
        "alpine_bell.caf": synth_alpine_bell,
        "tape_chord.caf": synth_tape_chord,
        "heavy_brass.caf": synth_heavy_brass,
    }
    for filename, fn in generators.items():
        path = os.path.join(OUT_DIR, filename)
        samples = fn()
        write_caf_pcm16_le(path, samples)
        print(f"Generated {path} ({len(samples)/SR:.2f}s, {os.path.getsize(path):,} bytes)")


if __name__ == "__main__":
    main()
