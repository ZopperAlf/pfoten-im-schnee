"""Playful, cozy-arcade stylized SFX generator for 'Pfoten im Schnee'.

No uncanny TTS or muddy fake foley — just bright, charming, funny cartoon
& wooden-toy sounds (marimba, kalimba, bubbly pitch-bends, sparkles, yips).
"""

from __future__ import annotations

import math
import os
import random
import struct
import wave

MIX_RATE = 22050
OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "sfx")


def _pad(samples: list[float], delay_s: float) -> list[float]:
    return [0.0] * int(delay_s * MIX_RATE) + samples


def _mix(*tracks: list[float], gains: list[float] | None = None) -> list[float]:
    length = max((len(t) for t in tracks), default=0)
    out = [0.0] * length
    for idx, t in enumerate(tracks):
        g = gains[idx] if gains else 1.0
        for i, v in enumerate(t):
            out[i] += v * g
    return out


def _tiny_reverb(samples: list[float], wet: float = 0.16, tail_s: float = 0.12) -> list[float]:
    buf = samples + [0.0] * int(tail_s * MIX_RATE)
    n = len(buf)
    delays = [int(0.017 * MIX_RATE), int(0.027 * MIX_RATE)]
    rev = [0.0] * n
    for d in delays:
        cb = [0.0] * n
        lp = 0.0
        for i in range(n):
            prev = cb[i - d] if i >= d else 0.0
            lp = lp * 0.4 + prev * 0.6
            val = buf[i] + lp * 0.34
            cb[i] = val
            rev[i] += val
    s = wet / len(delays)
    return [buf[i] + rev[i] * s for i in range(n)]


def _write(name: str, samples: list[float], peak: float = 0.80) -> int:
    n = len(samples)
    fi = min(n, int(0.004 * MIX_RATE))
    fo = min(n, int(0.018 * MIX_RATE))
    for i in range(fi):
        samples[i] *= i / max(1, fi)
    for i in range(fo):
        samples[n - 1 - i] *= i / max(1, fo)
    m = max((abs(v) for v in samples), default=1.0)
    g = (peak / m) if m > 1e-6 else 1.0
    path = os.path.join(OUT_DIR, f"{name}.wav")
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(MIX_RATE)
        buf = bytearray(n * 2)
        for i, v in enumerate(samples):
            pcm = int(max(-32767, min(32767, round(v * g * 32767.0))))
            struct.pack_into("<h", buf, i * 2, pcm)
        wf.writeframes(buf)
    return os.path.getsize(path)


def _tone(f0: float, f1: float, dur: float, wave_type: str = "sine", vib_hz: float = 0.0, vib_amt: float = 0.0, decay: float = 3.2) -> list[float]:
    n = int(dur * MIX_RATE)
    out = [0.0] * n
    ph = 0.0
    for i in range(n):
        u = i / max(1, n - 1)
        t = i / MIX_RATE
        f = f0 * ((f1 / max(20.0, f0)) ** u)
        if vib_hz > 0.0:
            f *= 1.0 + vib_amt * math.sin(2.0 * math.pi * vib_hz * t)
        ph += f / MIX_RATE
        if ph >= 1.0:
            ph -= 1.0
        if wave_type == "tri":
            w = 2.0 * abs(2.0 * ph - 1.0) - 1.0
        elif wave_type == "soft_sq":
            w = math.tanh(2.4 * math.sin(2.0 * math.pi * ph))
        else:
            w = math.sin(2.0 * math.pi * ph)
        env = min(1.0, t / 0.006) * math.exp(-u * decay)
        out[i] = w * env
    return out


def _marimba(freq: float, dur: float = 0.18) -> list[float]:
    n = int(dur * MIX_RATE)
    out = [0.0] * n
    for i in range(n):
        t = i / MIX_RATE
        u = i / max(1, n - 1)
        env1 = min(1.0, t / 0.004) * math.exp(-u * 4.5)
        env2 = min(1.0, t / 0.002) * math.exp(-u * 12.0)
        out[i] = math.sin(2.0 * math.pi * freq * t) * env1 + 0.28 * math.sin(2.0 * math.pi * freq * 3.98 * t) * env2
    return out


def _sparkle(freq: float, dur: float = 0.20) -> list[float]:
    n = int(dur * MIX_RATE)
    out = [0.0] * n
    for i in range(n):
        t = i / MIX_RATE
        u = i / max(1, n - 1)
        env = min(1.0, t / 0.003) * math.exp(-u * 4.2)
        out[i] = (math.sin(2.0 * math.pi * freq * t) + 0.35 * math.sin(2.0 * math.pi * freq * 2.0 * t)) * env
    return out


def make_cmd_push() -> list[float]:
    """Funny bouncy double-chirp 'woo-HOOP!' boost."""
    hop1 = _tone(392.0, 659.25, 0.085, "tri", decay=2.2)
    hop2 = _pad(_tone(587.33, 1174.66, 0.13, "sine", vib_hz=18.0, vib_amt=0.04, decay=2.6), 0.075)
    ding = _pad(_sparkle(1318.5, 0.18), 0.12)
    return _tiny_reverb(_mix(hop1, hop2, ding, gains=[0.85, 1.0, 0.45]), wet=0.14)


def make_cmd_brake() -> list[float]:
    """Comical soft cartoon 'wiiiuuu-plop!' slow-down."""
    slide = _tone(680.0, 220.0, 0.22, "tri", vib_hz=14.0, vib_amt=0.05, decay=1.8)
    plop = _pad(_tone(290.0, 140.0, 0.09, "sine", decay=4.0), 0.16)
    return _tiny_reverb(_mix(slide, plop, gains=[0.9, 0.65]), wet=0.10)


def make_cmd_praise() -> list[float]:
    """Adorable bubbly heart-pop + rising kalimba sparkle!"""
    pop = _tone(340.0, 740.0, 0.07, "sine", decay=3.2)
    k1 = _pad(_marimba(659.25, 0.16), 0.055)
    k2 = _pad(_marimba(783.99, 0.18), 0.105)
    k3 = _pad(_sparkle(1046.5, 0.24), 0.155)
    return _tiny_reverb(_mix(pop, k1, k2, k3, gains=[0.6, 0.8, 0.85, 0.72]), wet=0.22)


def make_cmd_warm() -> list[float]:
    """Cozy bubbly warm mug chord shimmer."""
    c1 = _marimba(329.63, 0.26)
    c2 = _pad(_marimba(415.30, 0.26), 0.03)
    c3 = _pad(_marimba(493.88, 0.28), 0.06)
    sh = _pad(_sparkle(987.77, 0.24), 0.09)
    return _tiny_reverb(_mix(c1, c2, c3, sh, gains=[0.68, 0.62, 0.62, 0.30]), wet=0.24)


def make_bark() -> list[float]:
    """Cute cartoon 'yip!' puppy squeak (scales super well by breed pitch!)."""
    yip = _tone(460.0, 780.0, 0.075, "soft_sq", decay=2.0)
    down = _pad(_tone(760.0, 410.0, 0.075, "tri", decay=3.4), 0.055)
    return _tiny_reverb(_mix(yip, down, gains=[0.85, 0.72]), wet=0.10, tail_s=0.06)


def make_bell() -> list[float]:
    """Light, twinkling music-box sleigh ding."""
    d1 = _sparkle(1760.0, 0.16)
    d2 = _pad(_sparkle(2349.3, 0.14), 0.045)
    return _tiny_reverb(_mix(d1, d2, gains=[0.85, 0.55]), wet=0.18, tail_s=0.09)


def make_mode_neutral() -> list[float]:
    """Tiny wooden 'blop' when returning to Neutral."""
    return _marimba(392.0, 0.08)


def make_swipe_ui() -> list[float]:
    """Feather-light bubble pop."""
    return _tone(420.0, 640.0, 0.055, "sine", decay=3.8)


def make_ice_step() -> list[float]:
    """Playful icy 'zing-plip'."""
    z = _tone(1280.0, 780.0, 0.07, "sine", decay=3.5)
    p = _pad(_sparkle(1568.0, 0.11), 0.03)
    return _tiny_reverb(_mix(z, p, gains=[0.75, 0.65]), wet=0.12)


def make_wind_nudge() -> list[float]:
    """Elastic 'bwoip' bounce."""
    return _tone(310.0, 560.0, 0.095, "tri", vib_hz=24.0, vib_amt=0.06, decay=3.0)


def make_curve_whoosh() -> list[float]:
    """Playful smooth slide-whistle curve cue."""
    up = _tone(480.0, 720.0, 0.12, "sine", decay=2.0)
    dn = _pad(_tone(720.0, 520.0, 0.14, "sine", decay=2.8), 0.10)
    return _tiny_reverb(_mix(up, dn, gains=[0.75, 0.70]), wet=0.15)


def make_snack_crunch() -> list[float]:
    """Funny playful 'nom-nom-nom!' wooden pops."""
    p1 = _tone(320.0, 620.0, 0.055, "tri", decay=3.6)
    p2 = _pad(_tone(360.0, 700.0, 0.055, "tri", decay=3.6), 0.075)
    p3 = _pad(_tone(430.0, 860.0, 0.07, "sine", decay=3.0), 0.15)
    return _mix(p1, p2, p3, gains=[0.85, 0.9, 1.0])


def make_hit() -> list[float]:
    """Goofy soft cartoon 'boink-bonk!' instead of a harsh hit."""
    b1 = _tone(290.0, 125.0, 0.13, "tri", decay=2.4)
    b2 = _pad(_tone(440.0, 185.0, 0.14, "sine", vib_hz=28.0, vib_amt=0.12, decay=2.8), 0.05)
    return _mix(b1, b2, gains=[0.95, 0.72])


def make_lantern_miss() -> list[float]:
    """Tiny shy low 'boop'."""
    return _tone(280.0, 190.0, 0.08, "sine", decay=3.8)


def make_warn_low() -> list[float]:
    """Gentle cute 'boop-bop' marimba reminder."""
    return _mix(_marimba(440.0, 0.12), _pad(_marimba(349.23, 0.16), 0.11), gains=[0.85, 0.9])


def make_milestone() -> list[float]:
    """Sunny sparkly midpoint/endspurt arpeggio."""
    notes = [(523.25, 0.0), (659.25, 0.055), (783.99, 0.11), (1046.5, 0.165)]
    tracks = [_pad(_marimba(f, 0.22), off) for f, off in notes]
    tracks.append(_pad(_sparkle(1318.5, 0.28), 0.22))
    return _tiny_reverb(_mix(*tracks), wet=0.22, tail_s=0.16)


def make_rhythm_win() -> list[float]:
    notes = [(587.33, 0.0), (783.99, 0.055), (987.77, 0.11), (1174.66, 0.165)]
    tracks = [_pad(_sparkle(f, 0.24), off) for f, off in notes]
    return _tiny_reverb(_mix(*tracks), wet=0.22, tail_s=0.16)


def make_finish() -> list[float]:
    """Joyful playful cartoon victory jingle!"""
    seq = [
        (523.25, 0.00, 0.18),
        (659.25, 0.08, 0.18),
        (783.99, 0.16, 0.20),
        (1046.5, 0.24, 0.30),
        (783.99, 0.37, 0.16),
        (1046.5, 0.45, 0.42),
    ]
    tracks = [_pad(_marimba(f, d), off) for f, off, d in seq]
    tracks.append(_pad(_sparkle(1568.0, 0.42), 0.45))
    return _tiny_reverb(_mix(*tracks), wet=0.24, tail_s=0.20)


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    sounds = {
        "cmd_push": make_cmd_push(),
        "cmd_brake": make_cmd_brake(),
        "cmd_praise": make_cmd_praise(),
        "cmd_warm": make_cmd_warm(),
        "bark": make_bark(),
        "bell": make_bell(),
        "mode_neutral": make_mode_neutral(),
        "swipe_ui": make_swipe_ui(),
        "ice_step": make_ice_step(),
        "wind_nudge": make_wind_nudge(),
        "curve_whoosh": make_curve_whoosh(),
        "snack_crunch": make_snack_crunch(),
        "hit": make_hit(),
        "lantern_miss": make_lantern_miss(),
        "warn_low": make_warn_low(),
        "milestone": make_milestone(),
        "rhythm_win": make_rhythm_win(),
        "finish": make_finish(),
    }
    total = 0
    for name, data in sounds.items():
        sz = _write(name, data)
        total += sz
        print(f"  {name}.wav -> {sz / 1024:.1f} KB")
    print(f"Generated {len(sounds)} playful SFX ({total / 1024:.1f} KB total) in {OUT_DIR}")


if __name__ == "__main__":
    main()
